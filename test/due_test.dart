// 마감이 가까운 정도와 색 테스트 — 단계의 경계, 지원할 수 없는 공지에는 색 없음, 다섯 화면이 같은 색.
import 'package:final_starter/logic/deadline.dart';
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/theme.dart';
import 'package:final_starter/widgets/dday_box.dart';
import 'package:final_starter/widgets/deadline_card.dart';
import 'package:final_starter/widgets/due_pill.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 두 색의 대비 (WCAG). 작은 글자는 4.5 이상이어야 한다
double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

/// 목록 카드 한 장의 마감 알약
DuePill _pill(WidgetTester tester, int id) => tester.widget<DuePill>(
  find.descendant(
    of: find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == id),
    matching: find.byType(DuePill),
  ),
);

void main() {
  test('단계: 오늘~D-3 · D-4~D-7 · D-8부터 · 지남', () {
    DueLevel level(int? daysLeft) => dueLevelOf(daysLeft, Verdict.ok);
    expect([0, 1, 3].map(level), everyElement(DueLevel.urgent));
    expect([4, 7].map(level), everyElement(DueLevel.soon));
    expect([8, 30, null].map(level), everyElement(DueLevel.later));
    expect([-1, -30].map(level), everyElement(DueLevel.quiet));
  });

  test('지원할 수 없는 공지는 마감이 가까워도 색을 쓰지 않는다', () {
    for (final v in Verdict.values) {
      expect(
        dueLevelOf(1, v),
        v.isBlocked ? DueLevel.quiet : DueLevel.urgent,
        reason: v.label,
      );
    }
    expect(dueLevelOf(1, null), DueLevel.urgent); // 내 조건을 아직 못 읽었을 때
  });

  test('모든 단계의 글자는 바탕과의 대비가 4.5 이상이다', () {
    for (final level in DueLevel.values) {
      final (background, text) = dueColors(level);
      expect(
        _contrast(background, text),
        greaterThanOrEqualTo(4.5),
        reason: level.name,
      );
    }
    expect(dueColors(DueLevel.urgent), (AppColors.errorBg, AppColors.error));
    expect(dueColors(DueLevel.soon), (AppColors.soonBg, AppColors.soonText));
  });

  testWidgets('목록 카드: 시계 아이콘과 글자가 있고, 시작 전 공지도 마감 기준으로 색을 고른다', (tester) async {
    // 12/23: 2261 D-5 · 2264 시작 전 D-12 · 1945058 등 / 다른 전공 견본은 내일 마감
    const other = Notice(
      id: 9,
      title: '견본 다른 전공',
      majors: '문화미디어',
      date: '2026-12-20',
      end: '2026-12-24',
    );
    const early = Notice(
      id: 8,
      title: '견본 내일 시작',
      date: '2026-12-20',
      start: '2026-12-24',
      end: '2026-12-26',
    );
    await pumpSeedApp(
      tester,
      notices: [demoNotice(2261), demoNotice(2264), other, early],
      today: DateTime(2026, 12, 23),
    );
    for (final (id, text, level) in [
      (2261, 'D-5', DueLevel.soon),
      (2264, '12/28 시작 · 마감 D-12', DueLevel.later),
      (8, '내일 시작 · 마감 D-3', DueLevel.urgent),
      (9, 'D-1', DueLevel.quiet),
    ]) {
      expect((_pill(tester, id).text, _pill(tester, id).level), (text, level));
    }
    expect(
      find.descendant(
        of: find.byType(DuePill),
        matching: find.byIcon(Icons.schedule),
      ),
      findsNWidgets(4),
    );
  });

  testWidgets('상세 · 일정 · 지원 예정 · 받은 알림도 같은 단계를 쓴다', (tester) async {
    await pumpSeedApp(
      tester,
      notices: [demoNotice(2261)],
      planned: [2261],
      today: DateTime(2026, 12, 28),
    );
    void expectPill(Finder where) {
      final pill = tester.widget<DuePill>(
        find.descendant(of: where, matching: find.byType(DuePill)),
      );
      expect((pill.text, pill.level), ('오늘 마감', DueLevel.urgent));
    }

    void expectBox() {
      final big = tester.widget<Text>(
        find.descendant(of: find.byType(DdayBox), matching: findText('오늘')),
      );
      expect(big.style?.color, AppColors.error);
    }

    expectPill(find.byType(NoticeCard));
    await tester.tap(find.byTooltip('받은 알림'));
    await tester.pumpAndSettle();
    expectBox();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();

    await openPlans(tester, count: 1);
    expectBox();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expectPill(find.byType(DeadlineCard));

    await tester.tap(find.byType(DeadlineCard));
    await tester.pumpAndSettle();
    expectPill(find.byType(Scaffold).last);
  });
}
