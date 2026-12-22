// 일정 달력 — 달력 칸을 채우고 날짜별 마감을 묶는 순수 함수.
import 'deadline.dart';

/// 마감일이 있는 공지 한 건
typedef DayItem = ({
  Due due,
  DateTime day, // 마감일
  bool planned, // 지원 예정에 담았나
  bool blocked, // 안 되는 공지(미해당 · 마감 · 다른 전공)인가
});

/// [month]의 달력 칸. 일요일부터 시작하고, 1일 앞의 빈칸은 null
List<DateTime?> monthCells(DateTime month) {
  final blanks = DateTime(month.year, month.month).weekday % 7; // 일요일 = 0
  final days = DateTime(month.year, month.month + 1, 0).day;
  return [
    for (var i = 0; i < blanks; i++) null,
    for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
  ];
}

/// [by]달 뒤의 1일. 12월에서 한 달 뒤는 다음 해 1월이다
DateTime addMonths(DateTime month, int by) =>
    DateTime(month.year, month.month + by);

/// 스위치 두 개를 거친 공지. 내가 담은 공지는 안 되는 공지여도 빼지 않는다
List<DayItem> visibleItems(
  Iterable<DayItem> items, {
  required bool hideBlocked,
  required bool plannedOnly,
}) => [
  for (final i in items)
    if (i.planned || (!plannedOnly && !(hideBlocked && i.blocked))) i,
];

/// 날짜별로 묶는다. 같은 날은 담은 공지가 먼저, 그다음 번호가 큰 것부터
Map<DateTime, List<DayItem>> groupByDay(Iterable<DayItem> items) {
  final days = <DateTime, List<DayItem>>{};
  for (final i in items) {
    days.putIfAbsent(i.day, () => []).add(i);
  }
  for (final list in days.values) {
    list.sort(_inDay);
  }
  return days;
}

/// 오늘부터 가까운 마감 [take]건
List<DayItem> upcoming(Iterable<DayItem> items, {int take = 5}) {
  final next = [
    for (final i in items)
      if ((i.due.daysLeft ?? -1) >= 0) i,
  ];
  next.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    return byDay != 0 ? byDay : _inDay(a, b);
  });
  return next.take(take).toList();
}

int _inDay(DayItem a, DayItem b) => a.planned != b.planned
    ? (a.planned ? -1 : 1)
    : b.due.notice.id.compareTo(a.due.notice.id);
