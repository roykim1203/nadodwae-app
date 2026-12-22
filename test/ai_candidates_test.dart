// AI 조건 후보 테스트 — 준비한 답을 로딩 뒤 보여 주고, 받아들여도 판정은 그대로다.
// Chrome 테스트에서는 앱에 넣은 파일(assets)을 읽을 수 없어서 가짜 파일을 넣는다.
import 'dart:convert';

import 'package:final_starter/config.dart';
import 'package:final_starter/data/ai_answer_source.dart';
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/widgets/ai_candidates_card.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:final_starter/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _button = 'AI로 조건 후보 보기';
const _label = 'AI가 만든 후보 · 준비한 예시 답변';
const _notUsed = '판정에는 쓰지 않아요. 원문에서 확인한 조건만 판정에 써요.';

const _file = '''
{"notices": {"2259": {"candidates": [
  {"field": "majorAssigned", "label": "견본 조건 하나", "evidence": "견본 근거 하나", "confidence": "높음"},
  {"field": "gpa", "label": "견본 조건 둘", "evidence": "견본 근거 둘", "confidence": "낮음", "note": "견본 주의"}
]}}}''';

/// 앱에 넣은 파일 대신 [text]를 준다. null이면 읽기에 실패한다
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.text);

  String? text;

  @override
  Future<ByteData> load(String key) async {
    final text = this.text;
    if (key != aiAnswerFile || text == null) throw FlutterError('가짜 파일 오류');
    return ByteData.sublistView(utf8.encode(text));
  }
}

/// 공지 하나만 있는 목록에서 상세를 연다
Future<void> _open(
  WidgetTester tester,
  AssetBundle bundle, {
  Notice notice = demoOnlyNotice,
  double width = 390,
}) async {
  longScreen(tester, width: width);
  await tester.pumpWidget(
    DefaultAssetBundle(
      bundle: bundle,
      child: AppRoot(
        repository: FakeNoticeRepository(seed: [notice]),
        today: DateTime(2026, 12, 21),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byType(NoticeCard));
  await tester.pumpAndSettle();
}

/// 버튼을 누르고 로딩이 끝날 때까지 기다린다
Future<void> _ask(WidgetTester tester, {String button = _button}) async {
  await tester.tap(find.text(button));
  await tester.pump();
  expect(find.byType(LoadingView), findsOneWidget);
  await tester.pump(aiMockDelay - const Duration(milliseconds: 100));
  expect(find.byType(LoadingView), findsOneWidget); // 5초를 다 기다린다
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
  expect(find.byType(LoadingView), findsNothing);
}

void main() {
  testWidgets('로딩 5초 뒤 후보가 보이고, AI가 만든 것이라는 표시가 늘 있다', (tester) async {
    expect(aiMockDelay, const Duration(seconds: 5));
    await _open(tester, _FakeBundle(_file));
    expect(find.text(_label), findsOneWidget);
    expect(find.text(_notUsed), findsOneWidget);
    await _ask(tester);

    expect(find.text(_label), findsOneWidget);
    expect(find.text(_notUsed), findsOneWidget);
    expect(find.text('견본 조건 하나'), findsOneWidget);
    expect(find.text('원문 · “견본 근거 하나”'), findsOneWidget);
    expect(find.text('확신 높음'), findsOneWidget);
    expect(find.text('확신 낮음'), findsOneWidget);
    expect(find.text('주의 · 견본 주의'), findsOneWidget);
    expect(find.text('받아들임 0 · 버림 0'), findsOneWidget);
  });

  testWidgets('받아들여도 판정은 그대로다', (tester) async {
    await _open(tester, _FakeBundle(_file));
    expect(find.text('조건 미정리'), findsOneWidget);
    await _ask(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '받아들임').first);
    await tester.tap(find.widgetWithText(ChoiceChip, '버림').last);
    await tester.pumpAndSettle();
    expect(find.text('받아들임 1 · 버림 1'), findsOneWidget);
    expect(find.text('조건 미정리'), findsOneWidget);

    // 잘못 눌렀으면 다시 눌러 되돌린다
    await tester.tap(find.widgetWithText(ChoiceChip, '받아들임').first);
    await tester.pumpAndSettle();
    expect(find.text('받아들임 0 · 버림 1'), findsOneWidget);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.text('조건 미정리'), findsOneWidget);
  });

  testWidgets('준비한 답이 없는 공지는 없다고 알려 준다', (tester) async {
    await _open(
      tester,
      _FakeBundle(_file),
      notice: const Notice(id: 9, title: '견본 공지'),
    );
    await _ask(tester);
    expect(find.text('이 공지는 준비한 예시 답변이 없어요'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('파일을 못 읽으면 오류를 알리고, 다시 시도하면 보인다', (tester) async {
    final bundle = _FakeBundle(null);
    await _open(tester, bundle);
    await _ask(tester);
    expect(find.text('준비한 답을 읽지 못했어요.'), findsOneWidget);

    bundle.text = _file;
    await _ask(tester, button: '다시 시도');
    expect(find.text('견본 조건 하나'), findsOneWidget);
  });

  testWidgets('조건을 정리한 공지에는 카드가 없다', (tester) async {
    await pumpSeedApp(tester);
    await tester.tap(find.byType(NoticeCard).first);
    await tester.pumpAndSettle();
    expect(find.byType(AiCandidatesCard), findsNothing);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _open(tester, _FakeBundle(_file), width: 320);
    await _ask(tester);
    expect(tester.takeException(), isNull);
  });
}
