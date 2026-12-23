// 판정 묶음 — 목록을 "지원 가능 · 확인 필요 · 안내 · 안 되는 공지"로 나누는 순수 함수.
// 판정(logic/judge.dart)은 바꾸지 않고, 나온 판정을 어디에 모아 어떤 순서로 보여 줄지만 정한다.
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

/// 목록의 정렬. 두 순서를 한 목록에 섞으면 무엇이 급한지 알기 어려워서 하나만 고르게 한다
enum NoticeSort {
  deadline('마감순'),
  newest('최신순');

  const NoticeSort(this.label);
  final String label;
}

/// 목록에 차례로 보일 묶음. 제목이 null이면 묶지 않은 한 줄이다
typedef NoticeSection = ({String? title, List<Due> items});

/// 고른 정렬대로 나눈 목록. [newestFirst]는 최신순으로 받는다.
/// 마감순은 판정별로 묶고, 최신순은 지원 가능 · 확인 필요 · 안내를 한 줄로 합친다.
/// 안 되는 공지는 두 정렬 모두 맨 아래에 접어 두므로 여기에 넣지 않는다
List<NoticeSection> sectionsBy(
  NoticeSort sort,
  List<Due> newestFirst,
  VerdictGroup Function(Due) groupIn,
) {
  List<Due> only(VerdictGroup group) => [
    for (final d in newestFirst)
      if (groupIn(d) == group) d,
  ];
  final sections = <NoticeSection>[
    if (sort == NoticeSort.newest)
      (
        title: null,
        items: [
          for (final d in newestFirst)
            if (groupIn(d) != VerdictGroup.blocked) d,
        ],
      )
    else
      for (final group in VerdictGroup.chips)
        (title: group.title, items: orderIn(group, only(group))),
  ];
  return [
    for (final s in sections)
      if (s.items.isNotEmpty) s,
  ];
}
