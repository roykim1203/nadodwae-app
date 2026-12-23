// 알림 규칙 — 무엇이 새 공지이고 무엇을 알릴지 정하는 순수 함수.
import '../models/notice.dart';
import 'judge.dart';

/// 처음 보는 번호의 공지만 고른다.
/// [seen]이 null이면 앱을 켜고 처음 읽은 것이라, 모두 처음 보지만 새 공지로 치지 않는다
List<Notice> firstSeen(List<Notice> notices, Set<int>? seen) => seen == null
    ? const []
    : [
        for (final n in notices)
          if (!seen.contains(n.id)) n,
      ];

/// 새 공지를 배너와 받은 알림으로 알릴까.
/// 판정이 바뀐 공지에는 이 규칙을 쓰지 않는다. "지원 가능 → 미해당"은 꼭 알아야 하기 때문이다
bool shouldAnnounce(Verdict verdict, {required bool onlyEligible}) =>
    !(onlyEligible && verdict.isBlocked);

/// 알림이 온 때: 방금 · 5분 전 · 3시간 전 · 12/21
String timeAgo(DateTime at, DateTime now) {
  final gap = now.difference(at);
  if (gap.inMinutes < 1) return '방금';
  if (gap.inHours < 1) return '${gap.inMinutes}분 전';
  if (gap.inDays < 1) return '${gap.inHours}시간 전';
  return '${at.month}/${at.day}';
}

/// 알림이 어디까지 오는지 (설정과 받은 알림 화면이 같은 말을 쓴다)
const appOnlyAlerts = '새 공지와 판정 바뀜은 앱을 켜 둔 동안만 확인해요.';
const deadlineAlertsWhenClosed = '마감 알림은 앱을 꺼 두어도 와요.';
const deadlineAlertsIphoneOnly = '마감 알림은 아이폰 앱에서만 받을 수 있어요.';
