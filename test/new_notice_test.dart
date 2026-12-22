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

final _banner = find.byType(NewNoticeBanner);

/// 확인 주기 한 번이 지나고 결과가 화면에 올 때까지
Future<void> _nextCheck(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: pollSeconds));
  await tester.pump();
  expect(find.byType(LoadingView), findsNothing); // 확인하는 동안 목록이 그대로다
}

Future<void> _demoArrival(WidgetTester tester) async {
  await openProfileForm(tester);
  await tester.tap(find.text('앱 설정 · 시연 도구'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('새 공지 도착'));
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
    expect(find.text('새 공지'), findsNothing);
    await _nextCheck(tester);
    expect(_banner, findsNothing);
  });

  testWidgets('새 공지를 찾으면 배너와 카드에 알리고, 보기를 누르면 상세로 간다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository.notices.add(_new);
    await _nextCheck(tester);
    await tester.pumpAndSettle();

    expect(_banner, findsOneWidget);
    expect(find.text('새 공지 · 방금 도착'), findsOneWidget);
    expect(
      find.descendant(of: _banner, matching: find.text('조건 미정리')),
      findsOneWidget,
    );
    final marked = tester
        .widgetList<NoticeCard>(find.byType(NoticeCard))
        .where((c) => c.isNew);
    expect(marked.map((c) => c.notice.id), [2270]);

    await tester.tap(find.text('보기').first);
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsOneWidget);
    expect(find.text('견본 새 공지'), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(_banner, findsNothing); // 배너는 닫혔고, 다음 확인에서 또 뜨지 않는다
    await _nextCheck(tester);
    expect(_banner, findsNothing);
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
    await openTab(tester, '지원 예정');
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

  testWidgets('움직임 줄이기면 배너가 바로 나타난다', (tester) async {
    final repository = await pumpSeedApp(tester);
    tester
        .element(find.byType(NoticeListScreen))
        .read<SettingsViewModel>()
        .setForceReduceMotion(true);
    repository.notices.add(_new);
    await _nextCheck(tester);
    expect(_pose(tester), (1, 0));
  });

  testWidgets('시연 "새 공지 도착": 2264가 새 공지로 뜨고, 누를 때마다 다시 뜬다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await _demoArrival(tester);
    await tester.pumpAndSettle();
    expect(find.byType(NoticeListScreen), findsOneWidget); // 공지 탭으로 왔다
    expect(tester.widget<NewNoticeBanner>(_banner).notice.id, demoArrivalId);
    expect(find.byType(NoticeCard), findsNWidgets(6)); // 공지가 늘지는 않는다

    await _demoArrival(tester);
    await tester.pumpAndSettle();
    expect(_banner, findsOneWidget);

    // 서버가 꺼져 있으면 시연 버튼은 이유를 알려 준다
    repository.fail = true;
    await _demoArrival(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('새 공지를 찾지 못했어요'), findsOneWidget);
  });

  testWidgets('시연 "새 공지 도착": 데모 모드(서버 없음)에서도 되고, 오류 상태였으면 정상으로 돌린다', (
    tester,
  ) async {
    longScreen(tester);
    await tester.pumpWidget(AppRoot(repository: MemoryNoticeRepository()));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await openProfileForm(tester);
    await tester.tap(find.text('앱 설정 · 시연 도구'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '오류'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);

    await _demoArrival(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.widget<NewNoticeBanner>(_banner).notice.id, demoArrivalId);
  });
}
