// 시작 화면 테스트 — 1.2초 뒤 공지 화면 · 누르면 건너뜀 · 움직임 줄이기면 바로.
import 'package:final_starter/main.dart';
import 'package:final_starter/screens/start_screen.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 앱을 새로 켠다
Future<FakeNoticeRepository> _start(WidgetTester tester) async {
  final repository = FakeNoticeRepository(seed: sixNotices);
  longScreen(tester);
  await tester.pumpWidget(
    AppRoot(repository: repository, today: DateTime(2026, 12, 21)),
  );
  await tester.pump();
  return repository;
}

void main() {
  testWidgets('질문이 체크로 바뀌고, 1.2초 뒤에는 공지 화면이다', (tester) async {
    final repository = await _start(tester);
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    expect(repository.noticeFetches, 1); // 이 동안 공지를 미리 읽는다

    await tester.pump(const Duration(milliseconds: 850));
    expect(find.text('?'), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(StartScreen), findsNothing);
    expect(find.byType(NoticeCard), findsWidgets);
    expect(repository.noticeFetches, 1); // 다시 읽지 않는다
    await tester.pumpAndSettle();
  });

  testWidgets('누르면 바로 넘어간다', (tester) async {
    await _start(tester);
    await tester.tap(find.byType(StartScreen));
    await tester.pump();
    expect(find.byType(StartScreen), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(NoticeCard), findsWidgets);
  });

  testWidgets('움직임 줄이기면 시작 화면 없이 바로 공지 화면이다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _start(tester);
    expect(find.byType(StartScreen), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(NoticeCard), findsWidgets);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    longScreen(tester, width: 320);
    await tester.pumpWidget(AppRoot(repository: FakeNoticeRepository()));
    await tester.pump();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  });
}
