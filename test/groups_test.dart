// 판정 묶음 테스트 — 실제 시드의 건수, 한 공지는 한 묶음, 묶음 안의 순서, 칩과 접어 둔 안 되는 공지.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/logic/groups.dart';
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _today = DateTime(2026, 12, 23);

/// 이수 4학기 · 평점 3.2 · 직전 18학점 · TOEFL 90 · 대한민국 국적
Profile _profile(String major) => Profile(
  major: major,
  semesters: 4,
  gpa: 3.2,
  credits: 18,
  toefl: 90,
  korean: true,
);

/// 교원 채용을 뺀 시드 공지를 묶음별로 나눈 번호
Map<VerdictGroup, Set<int>> _grouped(String major) {
  final groups = {for (final g in VerdictGroup.values) g: <int>{}};
  for (final n in demoNotices.where((n) => !n.isHiring)) {
    final detail = demoDetails.where((d) => d.id == n.id).firstOrNull;
    final judged = judge(n, detail, demoConditions, _profile(major), _today);
    groups[groupOf(judged.verdict)]!.add(n.id);
  }
  return groups;
}

List<NoticeCard> _cards(WidgetTester tester) =>
    tester.widgetList<NoticeCard>(find.byType(NoticeCard)).toList();
List<int> _ids(WidgetTester tester) => [
  for (final c in _cards(tester)) c.notice.id,
];

void main() {
  test('실제 공지 78건의 묶음별 건수 (12/23, 두 전공)', () {
    for (final (major, counts) in [
      ('응용정보공학', [6, 26, 7, 39]),
      ('국제통상', [5, 26, 7, 40]),
    ]) {
      final groups = _grouped(major);
      expect(groups.values.map((ids) => ids.length), counts, reason: major);
      // 모든 공지가 정확히 한 묶음에 들어간다
      final all = [for (final ids in groups.values) ...ids];
      expect(all, hasLength(78));
      expect(all.toSet(), hasLength(78));
    }
    expect(_grouped('응용정보공학')[VerdictGroup.eligible], {
      2264,
      2261,
      2258,
      1944837,
      1945086,
      2265,
    });
  });

  test('안 되는 공지 묶음은 알림에서 빼는 규칙과 같다', () {
    for (final v in Verdict.values) {
      expect(groupOf(v) == VerdictGroup.blocked, v.isBlocked, reason: v.label);
    }
  });

  test('순서: 지원 가능과 확인 필요는 마감 가까운 순, 마감일이 없으면 뒤. 나머지는 받은 그대로', () {
    final items = [
      (notice: const Notice(id: 1, date: '2026-12-22'), daysLeft: null),
      (notice: const Notice(id: 9, date: '2026-12-20'), daysLeft: 9),
      (notice: const Notice(id: 2, date: '2026-12-21'), daysLeft: 9),
      (notice: const Notice(id: 3, date: '2026-12-10'), daysLeft: 0),
      (notice: const Notice(id: 8, date: '2026-12-09'), daysLeft: null),
    ];
    List<int> order(VerdictGroup g) => [
      for (final d in orderIn(g, items)) d.notice.id,
    ];
    expect(order(VerdictGroup.eligible), [3, 2, 9, 1, 8]); // 마감이 같으면 최신순
    expect(order(VerdictGroup.check), [3, 2, 9, 1, 8]);
    expect(order(VerdictGroup.info), [1, 9, 2, 3, 8]);
    expect(order(VerdictGroup.blocked), [1, 9, 2, 3, 8]);
  });

  testWidgets('칩: 고른 묶음의 공지만 보이고, 다른 묶음은 한 건도 섞이지 않는다', (tester) async {
    await pumpSeedApp(
      tester,
      notices: demoNotices,
      today: _today,
      folded: true,
    );
    tester.view.physicalSize = const Size(390, 6000); // 26건도 한 화면에
    await tester.pumpAndSettle();
    for (final (group, count) in [
      (VerdictGroup.eligible, 6),
      (VerdictGroup.check, 26),
      (VerdictGroup.info, 7),
    ]) {
      await tester.tap(groupChip('${group.label} $count'));
      await tester.pumpAndSettle();
      expect(_cards(tester), hasLength(count));
      expect(
        {for (final c in _cards(tester)) groupOf(c.judgement.verdict)},
        {group},
      );
      // 한 묶음뿐이라 제목이 없다 ("안내"는 배지 글자와 같아서 빼고 본다)
      if (group != VerdictGroup.info) {
        expect(findText(group.title), findsNothing);
      }
      expect(findTextContaining('안 되는 공지'), findsNothing);
    }
  });

  testWidgets('모두: 제목을 단 묶음이 차례로 보이고, 안 되는 공지는 접어 둔다', (tester) async {
    // 마감: 2261 12/28 · 2264 1/4 / 2250 확인 필요 / 1945058 안내 / 2253 끝남 · 3487952 다른 전공
    await pumpSeedApp(
      tester,
      notices: [
        for (final id in [3487952, 2264, 1945058, 2253, 2261, 2250])
          demoNotice(id),
      ],
      folded: true,
    );
    expect(_ids(tester), [2261, 2264, 2250, 1945058]);
    final tops = [
      for (final t in ['지원할 수 있는 공지', '확인이 필요한 공지'])
        tester.getTopLeft(findText(t)).dy,
      tester.getTopLeft(findText('안 되는 공지 2건 보기')).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(findText('6건'), findsOneWidget);

    await tester.tap(findText('안 되는 공지 2건 보기'));
    await tester.pumpAndSettle();
    expect(_ids(tester).skip(4), [3487952, 2253]); // 최신순
    await tester.tap(findText('접기'));
    await tester.pumpAndSettle();
    expect(_ids(tester), hasLength(4));
  });

  testWidgets('고른 칩에 공지가 없으면 다음에 할 일을 알린다', (tester) async {
    await pumpSeedApp(tester, notices: [demoNotice(2250), demoNotice(2253)]);
    await tester.tap(groupChip('지원 가능 0'));
    await tester.pumpAndSettle();
    expect(findText('지금 지원할 수 있는 공지가 없어요. 확인 필요도 살펴보세요.'), findsOneWidget);
    await tester.tap(groupChip('안내 0'));
    await tester.pumpAndSettle();
    expect(findText('지금 안내 공지가 없어요. 모두에서 다른 공지를 살펴보세요.'), findsOneWidget);
  });
}
