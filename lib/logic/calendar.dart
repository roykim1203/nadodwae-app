// 일정 달력 — 달력 칸을 채우고 날짜별 마감과 일정을 묶는 순수 함수.
import '../models/notice.dart';
import 'deadline.dart';
import 'judge.dart';

/// 마감일이 있는 공지 한 건
typedef DayItem = ({
  Due due,
  DateTime day, // 마감일
  bool planned, // 지원 예정에 담았나
  bool blocked, // 안 되는 공지(미해당 · 마감 · 다른 전공)인가
});

/// 공지에 적힌 일정 한 건 (예: 12/29 성적 확인 · 정정 시작)
typedef EventItem = ({
  Notice notice,
  DateTime day,
  String label,
  bool planned, // 담은 공지의 일정인가
  bool blocked, // eventBlocked
});

/// 일정에서 뺄 공지: 미해당 · 다른 전공. 마감한 공지는 빼지 않는다.
/// 결과 발표나 이미 지난 행사도 달력에서 찾아볼 수 있어야 한다
bool eventBlocked(Verdict v) => v.isBlocked && v != Verdict.closed;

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

/// 스위치 두 개를 거친 마감. 내가 담은 공지는 안 되는 공지여도 빼지 않는다
List<DayItem> visibleItems(
  Iterable<DayItem> items, {
  required bool hideBlocked,
  required bool plannedOnly,
}) => [
  for (final i in items)
    if (i.planned || (!plannedOnly && !(hideBlocked && i.blocked))) i,
];

/// 스위치 두 개를 거친 일정. 규칙은 마감과 같다
List<EventItem> visibleEvents(
  Iterable<EventItem> events, {
  required bool hideBlocked,
  required bool plannedOnly,
}) => [
  for (final e in events)
    if (e.planned || (!plannedOnly && !(hideBlocked && e.blocked))) e,
];

/// 날짜별로 묶는다. 같은 날은 담은 공지가 먼저, 그다음 번호가 큰 것부터
Map<DateTime, List<DayItem>> groupByDay(Iterable<DayItem> items) =>
    _group(items, (i) => i.day, _inDay);

Map<DateTime, List<EventItem>> groupEvents(Iterable<EventItem> events) =>
    _group(events, (e) => e.day, _eventsInDay);

Map<DateTime, List<T>> _group<T>(
  Iterable<T> items,
  DateTime Function(T) dayOf,
  int Function(T, T) compare,
) {
  final days = <DateTime, List<T>>{};
  for (final i in items) {
    days.putIfAbsent(dayOf(i), () => []).add(i);
  }
  for (final list in days.values) {
    list.sort(compare);
  }
  return days;
}

/// 달력 한 칸에 찍는 점
enum DayDot { planned, deadline, event }

/// 한 칸의 점: 담은 마감 → 마감 → 일정 순서로, 합쳐서 최대 3개
List<DayDot> dotsOf(List<DayItem> items, List<EventItem> events) => [
  for (final i in items)
    if (i.planned) DayDot.planned,
  for (final i in items)
    if (!i.planned) DayDot.deadline,
  for (final _ in events) DayDot.event,
].take(3).toList();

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

/// [today]부터 가까운 일정 [take]건
List<EventItem> upcomingEvents(
  Iterable<EventItem> events,
  DateTime today, {
  int take = 3,
}) {
  final next = [
    for (final e in events)
      if (!e.day.isBefore(today)) e,
  ];
  next.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    return byDay != 0 ? byDay : _eventsInDay(a, b);
  });
  return next.take(take).toList();
}

int _eventsInDay(EventItem a, EventItem b) => a.planned != b.planned
    ? (a.planned ? -1 : 1)
    : b.notice.id.compareTo(a.notice.id);

int _inDay(DayItem a, DayItem b) => a.planned != b.planned
    ? (a.planned ? -1 : 1)
    : b.due.notice.id.compareTo(a.due.notice.id);
