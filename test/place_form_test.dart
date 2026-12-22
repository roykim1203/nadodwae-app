// 폼 검증 테스트 — 잘못 입력하면 안내가 뜨고, 바르게 고치면 안내가 사라진다.
// (저장은 다음 단계에서 "내 조건"으로 바꾸면서 만든다)
import 'package:final_starter/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// ☰ 서랍에서 폼을 연다
Future<void> _openForm(WidgetTester tester) async {
  await tester.pumpWidget(
    AppRoot(repository: FakeNoticeRepository(seed: sampleNotices)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('3 폼 (내 조건으로 바꿀 자리)'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('빈 칸으로 저장하면 검증 안내가 뜬다', (tester) async {
    await _openForm(tester);
    await tester.tap(find.byKey(const Key('btn-save')));
    await tester.pumpAndSettle();

    expect(find.text('이름을 입력하세요.'), findsOneWidget);
    expect(find.text('카테고리를 고르세요.'), findsOneWidget);

    // 1글자는 너무 짧다
    await tester.enterText(find.byKey(const Key('field-title')), '가');
    await tester.tap(find.byKey(const Key('btn-save')));
    await tester.pumpAndSettle();
    expect(find.text('이름은 2자 이상이어야 합니다.'), findsOneWidget);
  });

  testWidgets('바르게 입력하면 검증을 통과한다', (tester) async {
    await _openForm(tester);
    await tester.enterText(find.byKey(const Key('field-title')), '신촌 산책길');
    await tester.tap(find.byKey(const Key('field-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('산책').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn-save')));
    await tester.pumpAndSettle();

    expect(find.text('이름을 입력하세요.'), findsNothing);
    expect(find.text('카테고리를 고르세요.'), findsNothing);
    expect(find.text('입력을 확인했어요. 저장은 다음 단계에서 만들어요.'), findsOneWidget);
  });
}
