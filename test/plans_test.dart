// 아래 탭과 지원 예정 테스트 — 마감순 · 담기 · 빼기 · 실패하면 되돌리기 · 탭을 옮겨도 남는 것.
import 'dart:convert';

import 'package:final_starter/data/notice_repository.dart';
import 'package:final_starter/logic/deadline.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/screens/notice_detail_screen.dart';
import 'package:final_starter/screens/notice_list_screen.dart';
import 'package:final_starter/screens/plans_screen.dart';
import 'package:final_starter/screens/schedule_screen.dart';
import 'package:final_starter/widgets/band_card.dart';
import 'package:final_starter/widgets/dday_box.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:final_starter/widgets/plan_card.dart';
import 'package:final_starter/widgets/plan_toggle.dart';
import 'package:final_starter/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

Finder _card(int id) =>
    find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == id);

Future<void> _openDetail(WidgetTester tester, int id) async {
  await tester.tap(_card(id));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('뒤로'));
  await tester.pumpAndSettle();
}

void main() {
  test('마감순: 가까운 마감 → 이미 지난 공지 → 마감일 없는 공지', () {
    Due due(int id, int? days) => (notice: Notice(id: id), daysLeft: days);
    final sorted = sortByDeadline([
      due(1, null),
      due(2, -9),
      due(3, 14),
      due(4, 0),
      due(5, -1),
      due(6, 7),
    ]);
    expect(sorted.map((d) => d.notice.id), [4, 6, 3, 5, 2, 1]);
  });

  test('서버 요청: 담기는 POST /plans, 빼기는 DELETE /plans/{id}', () async {
    final sent = <http.Request>[];
    final repository = HttpNoticeRepository(
      client: MockClient((request) async {
        sent.add(request);
        return request.method == 'POST'
            ? http.Response('{"noticeId": 2264, "id": 3}', 201)
            : http.Response('{}', 200);
      }),
    );
    final plan = await repository.addPlan(2264);
    await repository.removePlan(plan.id);

    expect((plan.id, plan.noticeId), (3, 2264));
    expect(jsonDecode(sent[0].body), {'noticeId': 2264});
    expect('${sent[0].method} ${sent[0].url.path}', 'POST /plans');
    expect('${sent[1].method} ${sent[1].url.path}', 'DELETE /plans/3');
  });

  testWidgets('지원 예정: 마감 가까운 순으로 D-day · 판정 · 기간 · 준비가 보인다', (tester) async {
    await pumpSeedApp(tester, planned: [2265, 2250, 2253, 2261]);
    await openPlans(tester, count: 4);

    // 12월 21일 기준: 2261은 12/28, 2250은 1/5, 2253은 12/15에 끝남, 2265는 날짜 없음
    final boxes = tester.widgetList<DdayBox>(find.byType(DdayBox));
    expect(boxes.map((b) => b.daysLeft), [7, 15, -6, null]);
    expect(findText('D-7'), findsOneWidget);
    expect(findText('끝'), findsOneWidget);
    expect(findText('날짜 미기재'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(PlanCard), matching: findText('지원 가능')),
      findsOneWidget,
    );
    expect(findText('12/22(화) ~ 12/28(월)'), findsOneWidget);
    expect(findText('준비 · 온라인 신청서로 지원'), findsOneWidget);
  });

  testWidgets('담기 · 빼기: 상세와 지원 예정이 같은 상태를 본다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await _openDetail(tester, 2264);
    await tester.tap(findText('지원 예정에 담기'));
    await tester.pump();
    expect(findText('지원 예정에서 빼기'), findsOneWidget); // 서버 답 전에 먼저 바뀐다
    await tester.pumpAndSettle();
    expect(repository.plans.map((p) => p.noticeId), [2264]);
    // 어디서 다시 볼 수 있는지 알린다
    expect(findText('지원 예정에 담았어요. 일정의 책갈피에서 볼 수 있어요.'), findsOneWidget);

    await _back(tester);
    await openPlans(tester, count: 1);
    expect(find.byType(DdayBox), findsOneWidget);

    await tester.tap(find.byTooltip('지원 예정에서 빼기'));
    await tester.pumpAndSettle();
    expect(repository.plans, isEmpty);
    expect(findText('담아 둔 공지가 없어요'), findsOneWidget);

    // 비었을 때의 버튼은 지원 예정을 닫고 공지 탭으로 간다
    await tester.tap(findText('공지 보러 가기'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeListScreen), findsOneWidget);
    await _openDetail(tester, 2264);
    expect(findText('지원 예정에 담기'), findsOneWidget);
  });

  testWidgets('책갈피: 담은 수를 보이고 44 이상이며, 상세의 담기 버튼과 같은 아이콘이다', (tester) async {
    await pumpSeedApp(tester);
    await openTab(tester, '일정');
    expect(findText('지원 예정'), findsNothing); // 화면 맨 아래의 목록은 없앴다
    final empty = find.byTooltip('지원 예정');
    expect(
      tester.getSize(find.byType(BandButton)).shortestSide,
      greaterThanOrEqualTo(44),
    );
    expect(
      find.descendant(of: empty, matching: find.byIcon(Icons.bookmark_border)),
      findsOneWidget,
    );

    await openTab(tester, '공지');
    await _openDetail(tester, 2264);
    Finder icon(IconData data) => find.descendant(
      of: find.byType(PlanButton),
      matching: find.byIcon(data),
    );
    expect(icon(Icons.bookmark_border), findsOneWidget);
    await tester.tap(findText('지원 예정에 담기'));
    await tester.pumpAndSettle();
    expect(icon(Icons.bookmark), findsOneWidget); // 담으면 채워진다

    await _back(tester);
    await openTab(tester, '일정');
    final filled = find.byTooltip('지원 예정, 1건');
    expect(
      find.descendant(of: filled, matching: find.byIcon(Icons.bookmark)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: filled, matching: findText('1')),
      findsOneWidget,
    );
  });

  testWidgets('연달아 눌러도 같은 공지를 두 번 담지 않는다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await _openDetail(tester, 2264);
    final button = tester.getCenter(findText('지원 예정에 담기'));
    await tester.tapAt(button);
    await tester.tapAt(button);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tapAt(button);
    await tester.pumpAndSettle();
    expect(repository.plans.map((p) => p.noticeId), [2264]);
    expect(findText('지원 예정에서 빼기'), findsOneWidget);
  });

  testWidgets('담기 · 빼기에 실패하면 화면을 되돌리고 알린다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository.failPlanWrite = true;
    await _openDetail(tester, 2264);
    await tester.tap(findText('지원 예정에 담기'));
    await tester.pumpAndSettle();
    expect(findText('지원 예정에 담기'), findsOneWidget);
    expect(findTextContaining('지원 예정에 담지 못했어요'), findsOneWidget);

    repository.failPlanWrite = false;
    await tester.tap(findText('지원 예정에 담기'));
    await tester.pumpAndSettle();
    repository.failPlanWrite = true;
    await tester.tap(findText('지원 예정에서 빼기'));
    await tester.pumpAndSettle();
    expect(findText('지원 예정에서 빼기'), findsOneWidget);
    expect(findTextContaining('지원 예정에서 빼지 못했어요'), findsOneWidget);
    expect(repository.plans, hasLength(1));
  });

  testWidgets('오류 상태: 서버가 실패하면 다시 시도 버튼이 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(fail: true)),
    );
    await tester.pumpAndSettle();
    await openTab(tester, '일정');
    expect(find.byType(ErrorView), findsOneWidget);
    await openPlans(tester, count: 0);
    expect(find.byType(PlansScreen), findsOneWidget);
    expect(find.byType(ErrorView), findsOneWidget);
  });

  testWidgets('탭을 옮겨도 목록의 스크롤과 고른 분류가 남는다', (tester) async {
    await pumpSeedApp(tester);
    tester.view.physicalSize = const Size(390, 640);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '학사'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -150));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(_card(2261));

    await openTab(tester, '일정');
    expect(find.byType(ScheduleScreen), findsOneWidget);
    expect(find.byType(NoticeListScreen), findsNothing);
    await openTab(tester, '공지');
    expect(tester.getTopLeft(_card(2261)), before);
    expect(_card(2264), findsNothing); // 일반 공지는 여전히 걸러져 있다
  });

  testWidgets('지원 예정에서 연 상세는 뒤로 가면 지원 예정으로, 한 번 더 가면 일정으로 돌아온다', (
    tester,
  ) async {
    await pumpSeedApp(tester, planned: [2264]);
    await openPlans(tester, count: 1);
    await tester.tap(find.byType(PlanCard));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsOneWidget);
    await _back(tester);
    expect(find.byType(PlansScreen), findsOneWidget);
    await _back(tester);
    expect(find.byType(ScheduleScreen), findsOneWidget);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpSeedApp(tester, width: 320, planned: [2265, 2250, 2253, 2261]);
    await openPlans(tester, count: 4);
    expect(find.byType(PlanCard), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
