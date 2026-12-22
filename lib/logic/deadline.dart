// 마감 순서 — 지원 예정과 받은 알림이 같은 규칙으로 줄을 세우는 순수 함수.
import '../models/notice.dart';

/// 공지와 마감까지 남은 날. 원문에 마감일이 없으면 null, 지났으면 음수
typedef Due = ({Notice notice, int? daysLeft});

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
    return byDay != 0 ? byDay : b.notice.id.compareTo(a.notice.id);
  });
}
