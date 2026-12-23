// 배지 뒤집기 테스트 — 판정이 바뀐 배지만, 목록으로 돌아온 뒤에, 한 번만. 움직임 줄이기면 바로 바뀐다.
import 'package:final_starter/config.dart';
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/screens/notice_list_screen.dart';
import 'package:final_starter/screens/profile_form_screen.dart';
import 'package:final_starter/viewmodels/settings_view_model.dart';
import 'package:final_starter/widgets/flip_verdict_pill.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

/// 지금 뒤집히는 중인(기울어진) 배지의 공지 번호
Set<int> _flipping(WidgetTester tester) => {
  for (final card in find.byType(NoticeCard).evaluate())
    for (final t in tester.widgetList<Transform>(
      find.descendant(
        of: find.descendant(
          of: find.byWidget(card.widget),
          matching: find.byType(FlipVerdictPill),
        ),
        matching: find.byType(Transform),
      ),
    ))
      if (t.transform != Matrix4.identity())
        (card.widget as NoticeCard).notice.id,
};

/// [ms] 동안 화면을 20ms씩 넘기며, 뒤집힌 배지와 걸린 시간(ms)을 모은다
Future<Map<int, int>> _watch(WidgetTester tester, {int ms = 900}) async {
  final seen = <int, int>{};
  for (var t = 0; t < ms; t += 20) {
    await tester.pump(const Duration(milliseconds: 20));
    for (final id in _flipping(tester)) {
      expect(find.byType(ProfileFormScreen), findsNothing); // 목록이 다 보인 뒤에만
      seen[id] = (seen[id] ?? 0) + 20;
    }
  }
  return seen;
}

/// 사람처럼 조금씩 스크롤하며 그동안 뒤집힌 배지를 모은다 (한 번에 밀면 가운데 공지를 지나친다)
Future<List<int>> _scroll(WidgetTester tester, double step) async {
  final flipped = <int>[];
  for (var i = 0; i < 6; i++) {
    await tester.drag(find.byType(CustomScrollView), Offset(0, step));
    flipped.addAll((await _watch(tester, ms: 480)).keys);
  }
  return flipped;
}

Finder _label(int id, String text) => find.descendant(
  of: find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == id),
  matching: findText(text),
);

void main() {
  testWidgets('판정이 바뀐 배지만 420ms 동안 한 번 뒤집히고, 다시 그려도 반복하지 않는다', (tester) async {
    await pumpSeedApp(tester);
    await openProfileForm(tester);
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '2.7');
    await tapSave(tester);

    final seen = await _watch(tester);
    expect(seen.keys, [2264]);
    expect(seen[2264], closeTo(420, 40));
    expect(_label(2264, '미해당'), findsOneWidget);

    // 칩을 바꿨다 돌아오면 카드를 새로 그리지만 뒤집지 않는다
    await tester.tap(groupChip('지원 가능 3'));
    expect(await _watch(tester), isEmpty);
    await tester.tap(groupChip('모두'));
    expect(await _watch(tester), isEmpty);

    // 다시 저장해도 이번에 바뀐 것이 없으면 움직이지 않는다
    await openProfileForm(tester);
    await tapSave(tester);
    expect(await _watch(tester), isEmpty);
  });

  testWidgets('저장하면 "모두"의 맨 위로 돌아가고, 바뀐 공지가 "방금 바뀐 공지"에서 뒤집힌다', (tester) async {
    await pumpSeedApp(tester, notices: demoNotices, folded: true);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(groupChip('확인 필요 26'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    await openProfileForm(tester);
    await tester.ensureVisible(profileField('전 학년 평점 (4.3)'));
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '2.7');
    await tester.ensureVisible(findText('저장하고 다시 판정'));
    await tapSave(tester);

    // 실제 공지에서는 두 건이 바뀐다. 마감이 더 가까운 2264가 맨 위다
    expect((await _watch(tester)).keys.first, 2264);
    expect(_label(2264, '미해당'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(groupChip('모두')).selected, isTrue);
    expect(findText('나도돼').hitTestable(), findsOneWidget); // 목록 맨 위다
    final top = tester.widget<NoticeCard>(find.byType(NoticeCard).first);
    expect(top.notice.id, 2264);
    expect(
      tester.getTopLeft(findText('방금 바뀐 공지')).dy,
      lessThan(tester.getTopLeft(find.byType(NoticeCard).first).dy),
    );

    // 목록을 새로 읽으면 제자리(접어 둔 안 되는 공지)로 간다
    await tester.pump(const Duration(seconds: pollSeconds));
    await tester.pumpAndSettle();
    expect(findText('방금 바뀐 공지'), findsNothing);
    expect(_label(2264, '미해당'), findsNothing);
  });

  testWidgets('최신순에서 저장해도 정렬은 그대로고, 2264가 맨 위에서 뒤집힌다', (tester) async {
    await pumpSeedApp(tester, notices: demoNotices, folded: true);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await pickSort(tester, '최신순');
    await openProfileForm(tester);
    await tester.ensureVisible(profileField('전 학년 평점 (4.3)'));
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '2.7');
    await tester.ensureVisible(findText('저장하고 다시 판정'));
    await tapSave(tester);

    expect((await _watch(tester)).keys.first, 2264);
    expect(findText('정렬: 최신순'), findsOneWidget);
    expect(findText('방금 바뀐 공지'), findsOneWidget);
    final top = tester.widget<NoticeCard>(find.byType(NoticeCard).first);
    expect(top.notice.id, 2264);
    expect(_label(2264, '미해당'), findsOneWidget);
  });

  testWidgets('화면 밖에 있던 배지는 스크롤해서 보일 때 뒤집힌다', (tester) async {
    await pumpSeedApp(tester);
    tester.view.physicalSize = const Size(390, 740);
    await tester.pumpAndSettle();
    await openProfileForm(tester);
    await tester.ensureVisible(profileField('이수한 학기'));
    await tester.enterText(profileField('이수한 학기'), '');
    await tester.ensureVisible(findText('저장하고 다시 판정'));
    await tapSave(tester);

    final first = await _watch(tester);

    final second = await _scroll(tester, -200);
    // 학기를 비우면 세 건이 바뀐다. 보이던 것은 먼저, 화면 밖이던 것은 나중에 한 번씩
    expect(first, isNotEmpty);
    expect(second, isNotEmpty);
    expect([...first.keys, ...second], unorderedEquals([2264, 2261, 2258]));

    expect(await _scroll(tester, 200), isEmpty); // 다시 스크롤해도 반복하지 않는다
  });

  testWidgets('움직임 줄이기면 뒤집지 않고 바로 바뀐다', (tester) async {
    await pumpSeedApp(tester);
    tester
        .element(find.byType(NoticeListScreen))
        .read<SettingsViewModel>()
        .setForceReduceMotion(true);
    await openProfileForm(tester);
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '2.7');
    await tapSave(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    expect(find.byType(ProfileFormScreen), findsNothing);
    expect(_label(2264, '미해당'), findsOneWidget);
    expect(await _watch(tester), isEmpty);
  });
}
