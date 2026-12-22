// 내 조건 화면 아래쪽 테스트 — 다크패턴 예시(1개)와 앱 설정 시트.
import 'package:final_starter/screens/profile_form_screen.dart';
import 'package:final_starter/widgets/dark_pattern_demo.dart';
import 'package:final_starter/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _title = '다크패턴 예시 · 미리 체크된 선택';
const _notSent = '학습용 예시라서 실제로 보내는 곳은 없어요';
const _bad = '제휴 장학재단에 내 조건(학기·평점·어학) 제공에 동의합니다 (선택)';

bool? _checked(WidgetTester tester) =>
    tester.widget<Checkbox>(find.byType(Checkbox)).value;

Future<void> _openSettings(WidgetTester tester) async {
  await openProfileForm(tester);
  await tester.tap(find.text('앱 설정 · 시연 도구'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('다크패턴 예시: 처음엔 미리 체크, 정직한 버전은 체크 해제', (tester) async {
    await pumpSeedApp(tester);
    await openProfileForm(tester);
    expect(find.byType(DarkPatternDemo), findsOneWidget);
    expect(find.text(_title), findsOneWidget);
    expect(find.text(_notSent), findsOneWidget);
    expect(find.text(_bad), findsOneWidget);
    expect(_checked(tester), isTrue);

    await tester.tap(find.text('정직한 버전 보기'));
    await tester.pumpAndSettle();
    // 제목과 "보내는 곳은 없어요"는 어느 쪽에서나 보인다
    expect(find.text(_title), findsOneWidget);
    expect(find.text(_notSent), findsOneWidget);
    expect(find.text(_bad), findsNothing);
    expect(find.text('내 조건을 제휴 장학재단에 보낼까요?'), findsOneWidget);
    expect(_checked(tester), isFalse);
  });

  testWidgets('다크패턴 예시의 체크는 저장하는 내 조건에 들어가지 않는다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await openProfileForm(tester);
    expect(_checked(tester), isTrue);
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(repository.profile.toJson().keys, [
      'major',
      'semesters',
      'gpa',
      'credits',
      'toefl',
      'korean',
    ]);
    expect(find.text('다시 판정했어요 · 바뀐 공지는 없어요'), findsOneWidget);
  });

  testWidgets('앱 설정: 서랍 메뉴는 없고, 시트에 출처 두 줄이 보인다', (tester) async {
    await pumpSeedApp(tester);
    expect(find.byTooltip('메뉴'), findsNothing);
    await _openSettings(tester);

    expect(
      find.text(
        '학생 개인 프로젝트 · 학교 공식 앱이 아니에요\n'
        '디자인 참고: 응용정보공학전공 홈페이지 · 글꼴: Paperlogy (SIL OFL 1.1)',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    expect(find.text('시연 도구 · 발표용'), findsNothing);
    expect(find.byType(ProfileFormScreen), findsOneWidget);
  });

  testWidgets('앱 설정: 움직임 줄이기를 켜 두면 시트도 움직임 없이 열리고 닫힌다', (tester) async {
    await pumpSeedApp(tester);
    await _openSettings(tester);
    await tester.tap(find.text('움직임 줄이기'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    // 방금 켰어도 시트와 내 조건 화면이 움직임 없이 닫힌다
    await tester.tap(find.text('완료'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(Switch), findsNothing);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(ProfileFormScreen), findsNothing);
    await openProfileForm(tester);

    // 열자마자 제자리에 있고, 닫자마자 사라진다
    await tester.tap(find.text('앱 설정 · 시연 도구'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    final opened = tester.getTopLeft(find.text('완료'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('완료')), opened);
    await tester.tap(find.text('완료'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('시연 도구: 고르면 목록이 그 상태가 되고, 정상을 고르면 돌아온다', (tester) async {
    await pumpSeedApp(tester);
    await _openSettings(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '오류'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileFormScreen), findsNothing);
    expect(find.byType(ErrorView), findsOneWidget);
    // 되돌리는 방법이 지금 있는 자리로 안내된다
    expect(find.textContaining('앱 설정 · 시연 도구 → 정상'), findsOneWidget);

    await _openSettings(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '빈 목록'));
    await tester.pumpAndSettle();
    expect(find.byType(EmptyView), findsOneWidget);

    await _openSettings(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '로딩'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoadingView), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(LoadingView), findsNothing);

    await _openSettings(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '정상'));
    await tester.pumpAndSettle();
    expect(find.text(demoFirstTitle), findsOneWidget);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 시트가 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpSeedApp(tester, width: 320);
    await _openSettings(tester);
    expect(tester.takeException(), isNull);
  });
}
