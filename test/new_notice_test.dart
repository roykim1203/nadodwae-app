// 새 공지 확인과 배너 테스트 — 처음 보는 번호만, 로딩 화면 없이, 실패하면 조용히.
import 'package:final_starter/config.dart';
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/logic/alerts.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/screens/notice_detail_screen.dart';
import 'package:final_starter/screens/notice_list_screen.dart';
import 'package:final_starter/viewmodels/settings_view_model.dart';
import 'package:final_starter/widgets/new_notice_banner.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:final_starter/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

const _new = Notice(
  id: 2270,
  title: '견본 새 공지',
  category: '일반',
  date: '2026-12-21',
  link: 'https://example.com/2270',
);

/// 시드의 공지들보다 오래된 새 공지
const _old = Notice(
  id: 2100,
  title: '견본 오래된 공지',
  category: '일반',
  date: '2026-11-01',
);
const _other = Notice(
  id: 2269,
  title: '견본 다른 공지',
  category: '학사',
  date: '2026-12-21',
);

final _banner = find.byType(NewNoticeBanner);
final _flight = find.byType(ArrivalFlight);
final _dots = find.byKey(const Key('new-dot'));

/// 점이 붙은 [scope] 칸의 이름. 화면 낭독기에는 "새 공지 있음"까지 읽힌다
Finder _dotted(String scope) => find.byWidgetPredicate(
  (w) => w is Text && w.semanticsLabel == '$scope, 새 공지 있음',
);

/// 카드로 바뀌며 내려가는 그림의 자리
Rect _flightRect(WidgetTester tester) => tester.getRect(
  find.descendant(of: _flight, matching: find.byType(Material)).first,
);

/// 목록에 보이는 카드의 번호 (위에서부터)
List<int> _ids(WidgetTester tester) => [
  for (final c in tester.widgetList<NoticeCard>(find.byType(NoticeCard)))
    c.notice.id,
];
List<int> _newIds(WidgetTester tester) => [
  for (final c in tester.widgetList<NoticeCard>(find.byType(NoticeCard)))
    if (c.isNew) c.notice.id,
];

/// 새 공지를 찾고, 배너가 목록으로 합쳐지거나 접힐 때까지
Future<void> _merged(WidgetTester tester) async {
  await _nextCheck(tester);
  await tester.pumpAndSettle();
  await tester.pump(NewNoticeBanner.stay);
  await tester.pumpAndSettle();
}

/// 확인 주기 한 번이 지나고 결과가 화면에 올 때까지
Future<void> _nextCheck(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: pollSeconds));
  await tester.pump();
  expect(find.byType(LoadingView), findsNothing); // 확인하는 동안 목록이 그대로다
}

/// 배너의 흐린 정도(0~1)와 위로 떨어진 거리
(double, double) _pose(WidgetTester tester) {
  final opacity = tester.widget<Opacity>(
    find.descendant(of: _banner, matching: find.byType(Opacity)).first,
  );
  final move = tester.widget<Transform>(
    find.descendant(of: _banner, matching: find.byType(Transform)).first,
  );
  return (opacity.opacity, move.transform.getTranslation().y);
}

void main() {
  test('처음 보는 번호만 새 공지로 고른다', () {
    const notices = [Notice(id: 3), Notice(id: 2), Notice(id: 1)];
    expect(firstSeen(notices, {1, 2}).map((n) => n.id), [3]);
    expect(firstSeen(notices, {1, 2, 3}), isEmpty);
    expect(firstSeen(notices, null), isEmpty); // 앱을 켜고 처음 읽은 것
  });

  testWidgets('첫 불러오기와 바뀐 것이 없는 확인에서는 알리지 않는다', (tester) async {
    await pumpSeedApp(tester);
    expect(_banner, findsNothing);
    expect(findText('새 공지'), findsNothing);
    await _nextCheck(tester);
    expect(_banner, findsNothing);
  });

  testWidgets('새 공지: 배너가 3초 보인 뒤 목록 첫 카드로 합쳐지고, 카드에 "새 공지"가 붙는다', (
    tester,
  ) async {
    final repository = await pumpSeedApp(tester);
    repository.notices.add(_new);
    await _nextCheck(tester);
    await tester.pumpAndSettle();

    expect(_banner, findsOneWidget);
    expect(findText('새 공지 · 방금 도착'), findsOneWidget);
    expect(
      find.descendant(of: _banner, matching: findText('조건 미정리')),
      findsOneWidget,
    );
    expect(findText('보기'), findsNothing); // 배너 전체가 버튼이다
    expect(_ids(tester), isNot(contains(2270))); // 카드는 합쳐질 때 나타난다

    // 3초가 되면 내려가기 시작한다. 배너 자리와 카드 자리는 빈 칸이고 그 위를 지나간다
    final from = tester.getRect(
      find.descendant(of: _banner, matching: find.byType(InkWell)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(_banner, findsNothing);
    expect(_flight, findsOneWidget);
    expect(_flightRect(tester), rectMoreOrLessEquals(from));
    await tester.pump(const Duration(milliseconds: 325));
    final middle = _flightRect(tester);
    expect(middle.top, greaterThan(from.top));
    await tester.pump(const Duration(milliseconds: 324));
    final last = _flightRect(tester);

    await tester.pumpAndSettle();
    expect(_flight, findsNothing);
    expect(_ids(tester).first, 2270);
    expect(_newIds(tester), [2270]);
    expect(findText('새 공지'), findsOneWidget);
    // 움직임이 끝난 자리와 진짜 카드의 자리가 같아서 튀지 않는다
    expect(
      tester.getRect(find.byType(NoticeCard).first),
      rectMoreOrLessEquals(last, epsilon: 0.5),
    );

    await _nextCheck(tester); // 다음 확인에서 또 뜨지 않는다
    expect(_banner, findsNothing);
  });

  testWidgets('상세를 열면 "새 공지"가 사라지고, 다음에 새로 읽을 때 날짜 자리로 간다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository.notices.add(_old);
    await _merged(tester);
    expect(_ids(tester).first, _old.id); // 날짜가 오래돼도 읽을 때까지 맨 위
    await _nextCheck(tester);
    expect(_ids(tester).first, _old.id);

    await tester.tap(find.byType(NoticeCard).first);
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(findText('새 공지'), findsNothing);
    expect(_ids(tester).first, _old.id); // 보고 있던 목록은 그대로다
    expect(find.byTooltip('받은 알림'), findsOneWidget); // 종에서도 읽은 것이 된다

    await _nextCheck(tester);
    expect(_ids(tester).first, isNot(_old.id));
    expect(_ids(tester), contains(_old.id));
  });

  testWidgets('배너를 누르면 상세로 가고, 돌아오면 배너 없이 읽은 카드만 있다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository.notices.add(_new);
    await _nextCheck(tester);
    await tester.pumpAndSettle();
    await tester.tap(findText('견본 새 공지'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(_banner, findsNothing);
    expect(_ids(tester).first, 2270);
    expect(findText('새 공지'), findsNothing);
  });

  testWidgets('지금 보는 칸에 없는 공지면 배너가 접히고, 그 공지가 있는 칸에 점이 뜬다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await tester.tap(findText('연세대'));
    await tester.pumpAndSettle();
    repository.notices.add(_new); // GLC 공지
    await _nextCheck(tester);
    await tester.pumpAndSettle();
    expect(_banner, findsOneWidget);
    expect(_dots, findsNothing);

    final full = tester.getSize(_banner).height;
    final below = tester.getTopLeft(findText('연세대').first).dy;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 325));
    expect(_flight, findsNothing); // 합쳐질 자리가 없으니 날아가지 않는다
    final moved = below - tester.getTopLeft(findText('연세대').first).dy;
    expect(moved, inExclusiveRange(0, full));
    await tester.pumpAndSettle();
    expect(_banner, findsNothing);
    expect(_dotted('전체'), findsOneWidget);
    expect(_dotted('GLC'), findsOneWidget);
    expect(_dotted('연세대'), findsNothing);
    expect(_dots, findsNWidgets(2));

    // 칸을 열어 공지를 보면 점이 사라지고, 공지는 맨 위에 있다
    await tester.tap(findText('GLC').first);
    await tester.pumpAndSettle();
    expect(_dots, findsNothing);
    expect(_ids(tester).first, 2270);
    expect(findText('새 공지'), findsOneWidget);
  });

  testWidgets('고른 분류 때문에 안 보이는 공지도 점으로 알리고, 분류를 풀면 점이 사라진다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '학사'));
    await tester.pumpAndSettle();
    repository.notices.add(_new); // 일반 공지
    await _merged(tester);
    expect(_banner, findsNothing);
    expect(_dotted('전체'), findsOneWidget);
    expect(_dots, findsNWidgets(2)); // 전체 · GLC
    await tester.tap(find.widgetWithText(ChoiceChip, '전체'));
    await tester.pumpAndSettle();
    expect(_dots, findsNothing);
    expect(_ids(tester).first, 2270);
  });

  testWidgets('여러 건: 배너에 건수를 적고, 첫 공지만 합쳐진다. 나머지는 알약만 보인다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository.notices.addAll([_old, _new, _other]);
    await _nextCheck(tester);
    await tester.pumpAndSettle();
    expect(findText('새 공지 3건 · 방금 도착'), findsOneWidget);
    expect(
      find.descendant(of: _banner, matching: findText('견본 새 공지')),
      findsOneWidget,
    );
    expect(_newIds(tester), [_other.id, _old.id]);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(_ids(tester).take(3), [2270, _other.id, _old.id]);
    expect(_newIds(tester), [2270, _other.id, _old.id]);
  });

  testWidgets('움직이는 도중에 누르거나, 스크롤하거나, 탭을 바꾸면 바로 끝난 상태가 된다', (tester) async {
    final repository = await pumpSeedApp(tester);
    Future<void> expectEndedBy(Future<void> Function() act) async {
      await tapDemoArrival(tester);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(_flight, findsOneWidget);
      await act();
      await tester.pump();
      await tester.pump();
      expect(_flight, findsNothing);
      expect(_banner, findsNothing);
      await tester.pumpAndSettle();
      await openTab(tester, '공지');
      expect(_ids(tester).first, demoArrivalId);
      expect(_ids(tester), hasLength(6));
    }

    await expectEndedBy(() async {
      final touch = await tester.startGesture(const Offset(195, 20));
      await tester.pump();
      expect(_flight, findsNothing); // 떼기 전에 이미 끝났다
      await touch.up();
    });
    await expectEndedBy(() async {
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0.5);
    });
    await expectEndedBy(
      () => tester.tap(find.widgetWithText(NavigationDestination, '일정')),
    );
    expect(repository.notices, hasLength(6));
  });

  testWidgets('확인에 실패하면 화면은 그대로 두고 다음 주기에 다시 본다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository
      ..notices.add(_new)
      ..fail = true;
    await _nextCheck(tester);
    expect(find.byType(ErrorView), findsNothing);
    expect(find.byType(NoticeCard), findsNWidgets(6));
    expect(_banner, findsNothing);

    repository.fail = false;
    await _nextCheck(tester);
    expect(_banner, findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('배너는 14만큼 위에서 320ms 동안 내려오고, 다른 탭에 있으면 돌아왔을 때 내려온다', (
    tester,
  ) async {
    final repository = await pumpSeedApp(tester);
    await openTab(tester, '일정');
    repository.notices.add(_new);
    await _nextCheck(tester);
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.widgetWithText(NavigationDestination, '공지'));
    await tester.pump();
    expect(_pose(tester), (0, -14));
    await tester.pump(const Duration(milliseconds: 160));
    final (opacity, y) = _pose(tester);
    expect(opacity, inExclusiveRange(0, 1));
    expect(y, inExclusiveRange(-14, 0));
    await tester.pump(const Duration(milliseconds: 160));
    expect(_pose(tester), (1, 0));
    await tester.pumpAndSettle();
  });

  testWidgets('움직임 줄이기나 화면 낭독기면 배너 없이 첫 카드에 바로 나타난다', (tester) async {
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final repository = await pumpSeedApp(tester);
    final settings = tester
        .element(find.byType(NoticeListScreen))
        .read<SettingsViewModel>();
    settings.setForceReduceMotion(true);
    repository.notices.add(_new);
    await _nextCheck(tester);
    expect(_banner, findsNothing);
    expect(_newIds(tester), [2270]);
    expect(_ids(tester).first, 2270);

    settings.setForceReduceMotion(false);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    await tester.pumpAndSettle();
    expect(_banner, findsNothing); // 이미 끝난 배너가 되살아나지 않는다
    repository.notices.add(_old);
    await _nextCheck(tester);
    expect(_banner, findsNothing);
    expect(_newIds(tester), [_old.id, 2270]);
  });

  testWidgets('시연 "새 공지 도착": 2264가 새 공지로 뜨고, 누를 때마다 다시 뜬다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await tapDemoArrival(tester);
    await tester.pumpAndSettle();
    expect(find.byType(NoticeListScreen), findsOneWidget); // 공지 탭으로 왔다
    expect(tester.widget<NewNoticeBanner>(_banner).notice.id, demoArrivalId);
    expect(_ids(tester), hasLength(5)); // 원래 있던 카드가 배너로 다시 온다
    await tester.pump(NewNoticeBanner.stay);
    await tester.pumpAndSettle();
    expect(_ids(tester), hasLength(6)); // 공지가 늘지는 않는다
    expect(_ids(tester).first, demoArrivalId);

    await tapDemoArrival(tester);
    await tester.pumpAndSettle();
    expect(_banner, findsOneWidget);

    // 서버가 꺼져 있으면 시연 버튼은 이유를 알려 준다
    repository.fail = true;
    await tapDemoArrival(tester);
    await tester.pumpAndSettle();
    expect(findTextContaining('새 공지를 찾지 못했어요'), findsOneWidget);
  });

  testWidgets('시연 "새 공지 도착": 데모 모드(서버 없음)에서도 되고, 오류 상태였으면 정상으로 돌린다', (
    tester,
  ) async {
    longScreen(tester);
    await tester.pumpWidget(AppRoot(repository: MemoryNoticeRepository()));
    await tester.pumpAndSettle(); // 시작 화면이 끝날 때까지
    await tester.pump(const Duration(seconds: 1)); // 전공 목록을 마저 읽게
    await openTab(tester, '설정');
    await tester.tap(find.widgetWithText(ChoiceChip, '오류'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);

    await tapDemoArrival(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.widget<NewNoticeBanner>(_banner).notice.id, demoArrivalId);
  });
}
