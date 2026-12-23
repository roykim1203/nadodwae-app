// 판정 묶음 — 목록을 "지원 가능 · 확인 필요 · 안내 · 안 되는 공지"로 나누는 순수 함수.
// 판정(logic/judge.dart)은 바꾸지 않고, 나온 판정을 어디에 모아 보여 줄지만 정한다.
import 'deadline.dart';
import 'judge.dart';

/// 묶음 4개 (목록에 보이는 순서)
enum VerdictGroup {
  eligible('지원 가능', '지원할 수 있는 공지'),
  check('확인 필요', '확인이 필요한 공지'),
  info('안내', '안내'),
  blocked('안 되는 공지', '안 되는 공지');

  const VerdictGroup(this.label, this.title);
  final String label; // 칩에 쓰는 짧은 이름
  final String title; // 목록의 묶음 제목

  /// 고를 수 있는 칩. 안 되는 공지만 따로 볼 일은 없어서 "모두"에서 펼쳐 본다
  static const chips = [eligible, check, info];
}

/// 공지 하나는 반드시 한 묶음에만 들어간다
VerdictGroup groupOf(Verdict verdict) => switch (verdict) {
  Verdict.ok || Verdict.all => VerdictGroup.eligible,
  Verdict.check || Verdict.raw => VerdictGroup.check,
  Verdict.info => VerdictGroup.info,
  Verdict.no || Verdict.other || Verdict.closed => VerdictGroup.blocked,
};

/// 묶음 안의 순서. [newestFirst]는 최신순으로 받는다.
/// 지원 가능과 확인 필요는 마감이 가까운 순(마감일이 없으면 뒤), 나머지는 최신순 그대로
List<Due> orderIn(VerdictGroup group, List<Due> newestFirst) => switch (group) {
  VerdictGroup.eligible || VerdictGroup.check => sortByDeadline(newestFirst),
  VerdictGroup.info || VerdictGroup.blocked => newestFirst,
};
