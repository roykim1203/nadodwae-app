// 마감 순서 — 지원 예정과 받은 알림이 같은 규칙으로 줄을 세우는 순수 함수.
import '../models/notice.dart';

/// 공지와 마감까지 남은 날. 원문에 마감일이 없으면 null, 지났으면 음수
typedef Due = ({Notice notice, int? daysLeft});

/// 오늘부터 7일 안에 마감 (노란색으로 보여 주는 기준)
bool isDueSoon(int? daysLeft) =>
    daysLeft != null && daysLeft >= 0 && daysLeft <= 7;

/// 받은 알림의 "마감 7일 이내": 가까운 순
List<Due> dueSoon(Iterable<Due> items) =>
    sortByDeadline(items.where((d) => isDueSoon(d.daysLeft)));

/// 마감 가까운 순. 이미 지난 공지는 그 뒤, 마감일 없는 공지는 맨 뒤
List<Due> sortByDeadline(Iterable<Due> items) {
  int group(Due d) => switch (d.daysLeft) {
    null => 2,
    < 0 => 1,
    _ => 0,
  };
  return items.toList()..sort((a, b) {
    final byGroup = group(a).compareTo(group(b));
    if (byGroup != 0) return byGroup;
    // 지난 공지는 최근에 지난 것부터
    final byDay = (a.daysLeft ?? 0).abs().compareTo((b.daysLeft ?? 0).abs());
    if (byDay != 0) return byDay;
    // 마감이 같거나 둘 다 없으면 최신순
    final byDate = b.notice.date.compareTo(a.notice.date);
    return byDate != 0 ? byDate : b.notice.id.compareTo(a.notice.id);
  });
}
