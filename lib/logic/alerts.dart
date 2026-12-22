// 알림 규칙 — 무엇이 새 공지인지 정하는 순수 함수.
import '../models/notice.dart';

/// 처음 보는 번호의 공지만 고른다.
/// [seen]이 null이면 앱을 켜고 처음 읽은 것이라, 모두 처음 보지만 새 공지로 치지 않는다
List<Notice> firstSeen(List<Notice> notices, Set<int>? seen) => seen == null
    ? const []
    : [
        for (final n in notices)
          if (!seen.contains(n.id)) n,
      ];
