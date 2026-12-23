// 아이폰에서 본 화면 다듬기 테스트 — 상태 표시줄 자리, 낱말 단위 줄바꿈, 다크패턴 예시의 자리.
import 'package:final_starter/data/demo_data.dart';
import 'package:final_starter/theme.dart';
import 'package:final_starter/widgets/dark_pattern_demo.dart';
import 'package:final_starter/widgets/keep_words.dart';
import 'package:final_starter/widgets/navy_status_bar.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 아이폰의 상태 표시줄 높이
const _statusBar = 59.0;

/// 지금 보이는 화면을 끝까지 내리고, 시계가 있는 자리를 남색이 덮는지 본다
Future<void> _expectCovered(WidgetTester tester, Finder scroll) async {
  await tester.drag(scroll, const Offset(0, -260));
  await tester.pumpAndSettle();
  final cover = find.descendant(
    of: find.byType(NavyStatusBar).last,
    matching: find.byWidgetPredicate(
      (w) => w is IgnorePointer && w.child is ColoredBox,
    ),
  );
  expect(cover, findsOneWidget);
  expect(tester.getRect(cover), const Rect.fromLTWH(0, 0, 390, _statusBar));
  final box = tester.widget<IgnorePointer>(cover).child! as ColoredBox;
  expect(box.color, AppColors.navy);
}

void main() {
  testWidgets('일곱 화면 모두 아래로 내려도 상태 표시줄 자리는 남색이다', (tester) async {
    await pumpSeedApp(tester, planned: [2265, 2264, 2261, 2250]);
    tester.view.physicalSize = const Size(390, 600);
    tester.view.padding = const FakeViewPadding(top: _statusBar);
    await tester.pumpAndSettle();

    await _expectCovered(tester, find.byType(CustomScrollView));
    await openTab(tester, '일정');
    await _expectCovered(tester, find.byType(CustomScrollView));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('지원 예정, 4건'));
    await tester.pumpAndSettle();
    await _expectCovered(tester, find.byType(CustomScrollView));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await openTab(tester, '내 조건');
    await _expectCovered(tester, find.byType(SingleChildScrollView));
    await openTab(tester, '설정');
    await _expectCovered(tester, find.byType(ListView));

    await openTab(tester, '공지');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('받은 알림'));
    await tester.pumpAndSettle();
    await _expectCovered(tester, find.byType(ListView));
    await tester.drag(find.byType(ListView), const Offset(0, 900));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();

    // 카드가 아래 탭 막대에 가려 있어서 먼저 끌어 올린다
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NoticeCard).first);
    await tester.pumpAndSettle();
    await _expectCovered(tester, find.byType(ListView));
  });

  test('keepWords: 낱말 안에서만 글자를 붙이고, 12글자가 넘는 낱말은 그대로 둔다', () {
    const j = wordJoiner;
    expect(keepWords('전시회 안내'), '전$j시$j회 안$j내');
    expect(keepWords('가나다라마바사아자차카타'), contains(j)); // 12글자
    expect(keepWords('가나다라마바사아자차카타파'), isNot(contains(j)));
    expect(keepWords('줄\n바꿈  두 칸'), '줄\n바$j꿈  두 칸'); // 띄어쓰기는 그대로
    expect(keepWords(''), '');
    for (final n in [for (final n in demoNotices) n.title]) {
      expect(keepWords(n).replaceAll(j, ''), n);
    }
  });

  testWidgets('좁은 곳에서도 낱말 가운데에서 줄이 바뀌지 않고, 낭독기는 원래 글자를 읽는다', (tester) async {
    const text = '스타트업 전시회 참가자 모집 안내';
    Widget at(Widget child) => MaterialApp(
      home: Center(child: SizedBox(width: 90, child: child)),
    );
    // 줄이 바뀌는 자리의 글자들
    List<String> lines(WidgetTester tester) {
      final paragraph = tester.renderObject<RenderBox>(find.byType(RichText));
      final painter = TextPainter(
        text: tester.widget<RichText>(find.byType(RichText)).text,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: paragraph.constraints.maxWidth);
      final plain = painter.plainText;
      final result = <String>[];
      for (var at = 0; at < plain.length;) {
        final line = painter.getLineBoundary(TextPosition(offset: at));
        result.add(line.textInside(plain).replaceAll(wordJoiner, '').trim());
        at = line.end > at ? line.end : at + 1;
      }
      return result.where((l) => l.isNotEmpty).toList();
    }

    const style = TextStyle(fontSize: 20);
    await tester.pumpWidget(at(const Text(text, style: style)));
    final words = text.split(' ');
    bool whole(List<String> lines) =>
        lines.expand((l) => l.split(' ')).every(words.contains);
    expect(whole(lines(tester)), isFalse); // 그냥 두면 낱말이 끊긴다

    await tester.pumpWidget(at(const KeepText(text, style: style)));
    expect(whole(lines(tester)), isTrue);
    expect(find.bySemanticsLabel(text), findsOneWidget);
  });

  testWidgets('내 조건: 다크패턴 예시는 저장 버튼 아래에 있다', (tester) async {
    await pumpSeedApp(tester);
    await openProfileForm(tester);
    expect(
      tester.getTopLeft(find.byType(DarkPatternDemo)).dy,
      greaterThan(tester.getBottomLeft(findText('저장하고 다시 판정')).dy),
    );
    expect(findTextContaining('건이 보는 조건'), findsWidgets);
  });
}
