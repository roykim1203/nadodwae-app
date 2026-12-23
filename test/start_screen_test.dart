// 시작 화면 테스트 — 최신 공지를 확인했을 때만 체크로 바뀌고, 못 했으면 체크 없이 저장된 공지로 연다.
import 'dart:async';

import 'package:final_starter/logic/feed.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/screens/start_screen.dart';
import 'package:final_starter/widgets/new_notice_banner.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:final_starter/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _screen = find.byType(StartScreen);
final _checkIcon = find.byIcon(Icons.check_rounded);
const _waitText = '최신 공지를 확인하고 있어요';

/// 앱을 새로 켠다. [refresh]가 끝날 때까지 최신 공지를 받는 중이다
Future<FakeNoticeRepository> _start(
  WidgetTester tester, {
  Completer<void>? refresh,
  FeedState? result, // 확인한 결과. null이면 json-server
}) async {
  final repository = FakeNoticeRepository(seed: sixNotices)
    ..feedCheck = result == null ? null : (state: FeedState.checking, at: null);
  repository.onRefresh = () async {
    await refresh?.future;
    if (result != null) {
      repository.feedCheck = (state: result, at: DateTime(2026, 12, 23, 9, 5));
    }
  };
  longScreen(tester);
  await tester.pumpWidget(
    AppRoot(repository: repository, today: DateTime(2026, 12, 21)),
  );
  await tester.pump();
  return repository;
}

/// 0.05초씩 그리며 [ms]만큼 보낸다
Future<void> _wait(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms; i += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// 체크가 한 번이라도 보이는지 보면서 시작 화면이 끝날 때까지 기다린다. 끝난 때(ms)를 준다
Future<({bool checked, int ms})> _untilOpen(WidgetTester tester) async {
  var checked = false;
  var ms = 0;
  for (; _screen.evaluate().isNotEmpty && ms < 6000; ms += 50) {
    checked |= _checkIcon.evaluate().isNotEmpty;
    await tester.pump(const Duration(milliseconds: 50));
  }
  return (checked: checked, ms: ms);
}

/// 물음표(또는 체크)가 돌아간 모양
Matrix4 _turn(WidgetTester tester) => tester
    .widget<Transform>(
      find.descendant(of: _screen, matching: find.byType(Transform)),
    )
    .transform;

void main() {
  testWidgets('빨리 확인해도 0.8초는 질문을 보여 주고, 체크 뒤에 공지 화면을 연다', (tester) async {
    final repository = await _start(tester);
    expect(_screen, findsOneWidget);
    expect(repository.noticeFetches, 1); // 이 동안 공지를 미리 읽는다

    await _wait(tester, 750);
    expect(findText('?'), findsOneWidget);
    expect(_checkIcon, findsNothing);
    await _wait(tester, 400);
    expect(findText('?'), findsNothing);
    expect(_checkIcon, findsOneWidget);

    await _wait(tester, 500);
    expect(_screen, findsNothing);
    expect(find.byType(NoticeCard), findsWidgets);
    expect(repository.noticeFetches, 1); // 다시 읽지 않는다
    await tester.pumpAndSettle();
  });

  testWidgets('받는 중에는 "?"만 기울며 기다리고, 받으면 체크로 바뀐 뒤 열린다', (tester) async {
    final refresh = Completer<void>();
    await _start(tester, refresh: refresh, result: FeedState.latest);
    await _wait(tester, 400);
    final tilted = _turn(tester);
    expect(tilted.entry(1, 0), isNot(closeTo(0, 0.01))); // 기울었다
    await _wait(tester, 1000);
    expect(findText(_waitText), findsNothing);
    await _wait(tester, 200); // 1.5초가 넘었다
    expect(findText(_waitText), findsOneWidget);
    expect(findText('?'), findsOneWidget);
    expect(_checkIcon, findsNothing);

    refresh.complete();
    final opened = await _untilOpen(tester);
    expect(opened.checked, isTrue);
    expect(find.byType(NoticeCard), findsWidgets);
    expect(findText('12/23 09:05 확인'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('4초가 지나면 체크 없이 저장된 공지로 열고, 늦게 받으면 그때 바꾼다', (tester) async {
    final refresh = Completer<void>();
    final repository = await _start(
      tester,
      refresh: refresh,
      result: FeedState.latest,
    );
    final opened = await _untilOpen(tester);
    expect(opened.checked, isFalse);
    expect(opened.ms, inInclusiveRange(4000, 4400));
    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(NoticeCard), findsNWidgets(6));
    expect(findText(_waitText), findsOneWidget); // 아직 확인하지 못했다고 알린다

    repository.notices.add(
      const Notice(id: 2270, title: '견본 새 공지', date: '2026-12-21'),
    );
    refresh.complete();
    await tester.pumpAndSettle();
    await tester.pump(NewNoticeBanner.stay); // 배너로 알린 뒤 목록에 합쳐진다
    await tester.pumpAndSettle();
    expect(find.byType(NoticeCard), findsNWidgets(7));
    expect(findText('12/23 09:05 확인'), findsOneWidget);
  });

  testWidgets('인터넷이 없으면 체크 없이 저장된 공지로 열고, 그렇다고 알린다', (tester) async {
    await _start(tester, result: FeedState.offline);
    final opened = await _untilOpen(tester);
    expect(opened.checked, isFalse);
    expect(opened.ms, lessThan(1300));
    expect(find.byType(NoticeCard), findsWidgets);
    expect(findText('인터넷이 없어 저장된 공지를 보여 줘요'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('공지를 읽지 못하면 체크 없이 오류 화면을 연다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(fail: true)),
    );
    expect((await _untilOpen(tester)).checked, isFalse);
    expect(find.byType(ErrorView), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('누르면 바로 넘어간다', (tester) async {
    final refresh = Completer<void>();
    await _start(tester, refresh: refresh);
    await tester.tap(_screen);
    await tester.pump();
    expect(_screen, findsNothing);
    refresh.complete();
    await tester.pumpAndSettle();
    expect(find.byType(NoticeCard), findsWidgets);
  });

  testWidgets('움직임 줄이기면 기울이거나 뒤집지 않고 글자만 바뀐다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _start(tester);
    final still = _turn(tester);
    for (var i = 0; i < 15; i++) {
      await _wait(tester, 50);
      expect(_turn(tester), still);
    }
    expect(findText('?'), findsOneWidget);
    await _wait(tester, 100);
    expect(_checkIcon, findsOneWidget); // 옆면을 거치지 않고 바로 체크다
    expect(_turn(tester).entry(0, 0), closeTo(1, 0.001));
    await _untilOpen(tester);
    expect(find.byType(NoticeCard), findsWidgets);
    await tester.pumpAndSettle();
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final refresh = Completer<void>();
    await tester.pumpWidget(
      AppRoot(
        repository: FakeNoticeRepository()..onRefresh = () => refresh.future,
      ),
    );
    await _wait(tester, 1700);
    expect(findText(_waitText), findsOneWidget);
    expect(tester.takeException(), isNull);
    refresh.complete();
    await tester.pumpAndSettle();
  });
}
