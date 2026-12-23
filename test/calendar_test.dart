// 일정 달력 테스트 — 날짜별 마감과 일정 묶기 · 스위치 두 개 · 달 넘기기 · 오늘 0건일 때 다가오는 마감.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/logic/calendar.dart';
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/screens/notice_detail_screen.dart';
import 'package:final_starter/theme.dart';
import 'package:final_starter/widgets/deadline_card.dart';
import 'package:final_starter/widgets/event_line.dart';
import 'package:final_starter/widgets/month_calendar.dart';
import 'package:final_starter/widgets/plan_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 오늘(12월 23일)부터 [daysLeft]일 뒤가 마감인 공지
DayItem _item(
  int id,
  int daysLeft, {
  bool planned = false,
  bool blocked = false,
}) => (
  due: (notice: Notice(id: id), daysLeft: daysLeft),
  day: DateTime(2026, 12, 23 + daysLeft),
  planned: planned,
  blocked: blocked,
);

/// [day]일의 일정
EventItem _event(
  int id,
  int day, {
  bool planned = false,
  bool blocked = false,
}) => (
  notice: Notice(id: id),
  day: DateTime(2026, 12, day),
  label: '견본 일정',
  planned: planned,
  blocked: blocked,
);

Iterable<int> _ids(Iterable<DayItem> items) =>
    items.map((i) => i.due.notice.id);

/// 달력의 하루 칸
Finder _day(String label) => find.bySemanticsLabel(label);

Future<void> _tapSwitch(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// 시드 공지 전체와 2259를 담아 둔 상태로 12월 21일의 일정 탭을 연다
Future<void> _open(WidgetTester tester, {double width = 390}) async {
  await pumpSeedApp(
    tester,
    notices: demoNotices,
    planned: const [2259],
    width: width,
  );
  await openTab(tester, '일정');
}

void main() {
  test('달력 칸: 일요일부터 시작하고, 12월에서 넘기면 다음 해 1월이다', () {
    final december = monthCells(DateTime(2026, 12, 23));
    expect(december.take(3), [null, null, DateTime(2026, 12)]); // 1일은 화요일
    expect(december, hasLength(2 + 31));
    expect(december.last, DateTime(2026, 12, 31));

    expect(addMonths(DateTime(2026, 12, 23), 1), DateTime(2027));
    expect(addMonths(DateTime(2027), -1), DateTime(2026, 12));
    expect(monthCells(DateTime(2027)).take(6).last, DateTime(2027)); // 금요일
    // 1일이 일요일이면 앞에 빈칸이 없다
    expect(monthCells(DateTime(2026, 11)).first, DateTime(2026, 11));
  });

  test('날짜별 묶기: 같은 날끼리 모으고, 담은 공지가 먼저 온다', () {
    final days = groupByDay([
      _item(1, 5),
      _item(3, 5),
      _item(2, 5, planned: true),
      _item(4, 12),
    ]);
    expect(days.keys, {DateTime(2026, 12, 28), DateTime(2027, 1, 4)});
    expect(_ids(days[DateTime(2026, 12, 28)]!), [2, 3, 1]);
  });

  test('스위치 두 개: 안 되는 공지 빼기 · 담은 것만. 담은 공지는 늘 남는다', () {
    final items = [
      _item(1, 5),
      _item(2, 5, blocked: true),
      _item(3, 5, planned: true),
      _item(4, 5, planned: true, blocked: true),
    ];
    Iterable<int> shown(bool hideBlocked, bool plannedOnly) => _ids(
      visibleItems(items, hideBlocked: hideBlocked, plannedOnly: plannedOnly),
    );
    expect(shown(true, false), [1, 3, 4]);
    expect(shown(false, false), [1, 2, 3, 4]);
    expect(shown(true, true), [3, 4]);
    expect(shown(false, true), [3, 4]);
  });

  test('다가오는 마감: 지난 것을 빼고 가까운 순으로 5건', () {
    final items = [
      _item(9, -1),
      for (final left in [30, 4, 0, 12, 7, 20]) _item(left + 100, left),
    ];
    expect(_ids(upcoming(items)), [100, 104, 107, 112, 120]);
  });

  test('일정: 미해당 · 다른 전공만 빼고, 마감한 공지의 일정은 남긴다', () {
    expect(Verdict.values.where(eventBlocked), {Verdict.no, Verdict.other});
    final events = [
      _event(1, 29),
      _event(2, 29, blocked: true),
      _event(3, 29, planned: true, blocked: true),
      _event(4, 22),
    ];
    Iterable<int> shown(bool hideBlocked, bool plannedOnly) => visibleEvents(
      events,
      hideBlocked: hideBlocked,
      plannedOnly: plannedOnly,
    ).map((e) => e.notice.id);
    expect(shown(true, false), [1, 3, 4]);
    expect(shown(false, false), [1, 2, 3, 4]);
    expect(shown(true, true), [3]);

    // 지난 일정은 다가오는 일정에서 빼고, 같은 날은 담은 공지가 먼저
    final next = upcomingEvents(events, DateTime(2026, 12, 23), take: 2);
    expect(next.map((e) => e.notice.id), [3, 2]);
  });

  test('점: 담은 마감 → 마감 → 일정 순서로, 합쳐서 3개까지', () {
    final planned = _item(1, 5, planned: true), other = _item(2, 5);
    final event = _event(3, 28);
    const p = DayDot.planned, d = DayDot.deadline, e = DayDot.event;
    expect(dotsOf([other, planned], [event]), [p, d, e]);
    expect(dotsOf([planned, other, other], [event]), [p, d, d]);
    expect(dotsOf([other], [event, event, event]), [d, e, e]);
    expect(dotsOf(const [], [event]), [e]);
    expect(dotsOf(const [], const []), isEmpty);
  });

  testWidgets('오늘 마감이 없으면 다가오는 마감 5건이 보이고, 담은 공지는 아래에 늘 보인다', (tester) async {
    await _open(tester);
    expect(find.text('2026년 12월'), findsOneWidget);
    expect(_day('12월 21일, 오늘, 마감 없음'), findsOneWidget);
    expect(find.text('오늘 마감은 없어요'), findsOneWidget);
    expect(find.text('다가오는 마감'), findsOneWidget);
    expect(find.byType(DeadlineCard), findsNWidgets(5));
    expect(find.text('다가오는 일정'), findsOneWidget);
    final next = tester.widgetList<EventLine>(find.byType(EventLine));
    expect(next.map((e) => e.event.notice.id), [1945032, 1945030, 1945075]);
    expect(find.text('지원 예정 1건'), findsOneWidget);
    expect(find.byType(PlanCard), findsOneWidget);
  });

  testWidgets('날을 누르면 그날의 마감이 보이고, 담은 공지는 글자로도 적는다', (tester) async {
    await _open(tester);
    await tester.tap(_day('12월 28일, 마감 4건, 담은 공지 1건, 일정 1건'));
    await tester.pumpAndSettle();
    expect(find.text('12/28(월) 마감 4건'), findsOneWidget);
    expect(find.text('다가오는 마감'), findsNothing);
    final cards = tester.widgetList<DeadlineCard>(find.byType(DeadlineCard));
    expect(_ids(cards.map((c) => c.item)), [2259, 1945043, 2261, 2258]);
    expect(find.text('담은 공지'), findsOneWidget);
    expect(find.text('지원 예정 1건'), findsOneWidget);

    // 점은 3개까지, 담은 공지는 노란 점
    final dots = tester
        .widgetList<Container>(
          find.descendant(
            of: _day('12월 28일, 마감 4건, 담은 공지 1건, 일정 1건'),
            matching: find.byType(Container),
          ),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color);
    expect(dots, [AppColors.planDot, AppColors.okText, AppColors.okText]);

    await _tapSwitch(tester, '담은 것만');
    expect(find.text('12/28(월) 마감 1건'), findsOneWidget);
    expect(find.text('담지 않은 공지 5건은 뺐어요'), findsOneWidget);
  });

  testWidgets('12/29: 안내 일정 1건이 빈 점과 이름으로 보이고, 누르면 상세로 간다', (tester) async {
    await _open(tester);
    await tester.tap(_day('12월 29일, 마감 0건, 일정 1건'));
    await tester.pumpAndSettle();
    expect(find.text('12/29(화) 마감은 없어요'), findsOneWidget);
    expect(find.text('12/29(화) 일정 1건'), findsOneWidget);
    expect(find.text('다가오는 일정'), findsNothing);

    await tester.tap(find.text('성적 확인 · 정정 시작'));
    await tester.pumpAndSettle();
    final detail = tester.widget<NoticeDetailScreen>(
      find.byType(NoticeDetailScreen),
    );
    expect(detail.notice.id, 1945058);
  });

  testWidgets('1/6: 성적증명서 일정이 있고, 미해당 공지의 일정은 스위치로 뺀다', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('다음 달'));
    await tester.pumpAndSettle();
    await tester.tap(_day('1월 6일, 마감 0건, 일정 1건'));
    await tester.pumpAndSettle();
    expect(find.text('성적증명서 발급 시작 15:00'), findsOneWidget);
    expect(find.text('안 되는 공지(미해당 · 다른 전공)의 일정 1건은 뺐어요'), findsOneWidget);

    await _tapSwitch(tester, '안 되는 공지 빼기');
    expect(find.text('1/6(수) 일정 2건'), findsOneWidget);
    await _tapSwitch(tester, '담은 것만');
    expect(find.text('담지 않은 공지의 일정 2건은 뺐어요'), findsOneWidget);
  });

  testWidgets('지난달: 이미 끝난 행사도 일정으로 남아 있다', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('이전 달'));
    await tester.pumpAndSettle();
    expect(_day('11월 26일, 마감 0건, 일정 1건'), findsOneWidget);
  });

  testWidgets('안 되는 공지 빼기: 끄면 지난 마감도 볼 수 있다', (tester) async {
    await _open(tester);
    await tester.tap(_day('12월 17일, 마감 없음'));
    await tester.pumpAndSettle();
    expect(find.text('12/17(목) 마감은 없어요'), findsOneWidget);
    expect(find.text('안 되는 공지(미해당 · 마감 · 다른 전공) 1건은 뺐어요'), findsOneWidget);

    await _tapSwitch(tester, '안 되는 공지 빼기');
    expect(_day('12월 17일, 마감 1건'), findsOneWidget);
    expect(find.text('12/17(목) 마감 · 지났어요'), findsOneWidget);
  });

  testWidgets('달 넘기기: 12월 → 1월, 오늘을 누르면 돌아온다', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('다음 달'));
    await tester.pumpAndSettle();
    expect(find.text('2027년 1월'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^1월 4일, 마감')), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^1월 4일, 마감')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1/4(월) 마감'), findsWidgets);

    await tester.tap(find.text('오늘'));
    await tester.pumpAndSettle();
    expect(find.text('2026년 12월'), findsOneWidget);
    expect(find.text('오늘 마감은 없어요'), findsOneWidget);

    await tester.tap(find.byTooltip('이전 달'));
    await tester.pumpAndSettle();
    expect(find.text('2026년 11월'), findsOneWidget);
  });

  testWidgets('폭 360에서도 하루 칸이 44×44보다 작지 않다', (tester) async {
    await _open(tester, width: 360);
    final cells = find.descendant(
      of: find.byType(MonthCalendar),
      matching: find.byWidgetPredicate(
        (w) => w is InkWell && w.borderRadius != null,
      ),
    );
    final size = tester.getSize(cells.at(10));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });
}
