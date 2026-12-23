// 마감 알림 — 휴대폰에 미리 예약할 알림을 정하는 순수 함수. 예약은 viewmodels/reminder_view_model.dart가 한다.
// 앱을 꺼 두어도 오게 하려고, 서버 대신 아이폰의 알림 예약을 쓴다.
import '../models/notice.dart';
import 'judge.dart';

/// 아이폰은 앱마다 64개까지만 예약해 준다. 시연용 알림 등을 위해 조금 남긴다
const maxReminders = 60;

/// 알림이 오는 시각 (한국 시간 오전 9시)
const reminderHour = 9;

/// 마감이 있는 공지 한 건
typedef ReminderItem = ({
  Notice notice,
  DateTime deadline,
  Verdict verdict,
  bool planned, // 지원 예정에 담았나
});

/// 예약할 알림 하나. [day]의 오전 9시(한국 시간)에 온다
typedef Reminder = ({
  String id,
  String title,
  String body,
  DateTime day,
  bool planned,
});

/// 담은 공지는 마감 3일 전 · 1일 전 · 당일, 담지 않았지만 지원할 수 있는 공지는 3일 전 한 번.
/// 안내와 안 되는 공지(미해당 · 마감 · 다른 전공)는 예약하지 않는다.
/// 지난 시각을 빼고 가까운 순으로 [maxReminders]개까지
List<Reminder> remindersOf(Iterable<ReminderItem> items, DateTime now) {
  final reminders = [
    for (final item in items)
      for (final before in _daysBefore(item)) _reminder(item, before),
  ].where((r) => _at(r.day).isAfter(now)).toList();
  reminders.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) return byDay;
    // 같은 날이면 담은 공지가 먼저 (60개에서 잘릴 때 남도록)
    if (a.planned != b.planned) return a.planned ? -1 : 1;
    return a.id.compareTo(b.id);
  });
  return reminders.take(maxReminders).toList();
}

/// 마감 며칠 전에 알릴지
List<int> _daysBefore(ReminderItem item) => switch (item.verdict) {
  Verdict.info || Verdict.no || Verdict.closed || Verdict.other => const [],
  _ when item.planned => const [3, 1, 0],
  Verdict.ok || Verdict.all => const [3],
  _ => const [],
};

Reminder _reminder(ReminderItem item, int before) {
  final end = item.deadline;
  final when = switch (before) {
    0 => '오늘',
    1 => '내일',
    _ => '$before일 뒤',
  };
  return (
    id: '${item.notice.id}-$before',
    title: '$when 마감 · ${item.notice.titleOrPlaceholder}',
    body: [
      item.verdict.label,
      '${end.month}/${end.day}까지',
      if (item.planned) '담아 둔 공지',
    ].join(' · '),
    day: DateTime(end.year, end.month, end.day - before),
    planned: item.planned,
  );
}

/// 한국 시간 오전 9시의 실제 시각. 한국은 UTC보다 9시간 빠르다.
/// 휴대폰 시간대가 달라도 이미 지난 알림을 바르게 가려낸다
DateTime _at(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day, reminderHour - 9);
