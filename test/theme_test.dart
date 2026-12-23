// 테마 테스트 — docs/design.md에 숫자로 적은 높이와 색이 실제 위젯에 적용되는지 확인한다.
import 'package:final_starter/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 위젯 안에서 실제로 색이 칠해지는 상자. (눌리는 영역 48을 뺀 보이는 크기를 잰다)
Finder _box(Finder of) =>
    find.descendant(of: of, matching: find.byType(Material)).first;

Future<void> _pump(WidgetTester tester, Widget child, {Widget? bottom}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(child: child),
          bottomNavigationBar: bottom,
        ),
      ),
    );

void main() {
  testWidgets('앱 글꼴은 Paperlogy, 주 색은 navy, 바탕은 흰색', (tester) async {
    late ThemeData theme;
    await _pump(
      tester,
      Builder(
        builder: (context) {
          theme = Theme.of(context);
          return const SizedBox();
        },
      ),
    );
    expect(theme.colorScheme.primary, AppColors.navy);
    expect(theme.scaffoldBackgroundColor, Colors.white);
    // 모든 기본 글자가 같은 글꼴이고, 파일이 없는 굵기 500은 쓰지 않는다
    final t = theme.textTheme;
    for (final style in [
      t.titleLarge, t.titleMedium, t.titleSmall, //
      t.bodyLarge, t.bodyMedium, t.bodySmall,
      t.labelLarge, t.labelMedium, t.labelSmall,
    ]) {
      expect(style!.fontFamily, 'Paperlogy');
      expect(style.fontWeight, isNot(FontWeight.w500));
    }
  });

  testWidgets('칩: 높이 44 이상, 글자 13.5 · 600, 고르면 흰 글자', (tester) async {
    await _pump(
      tester,
      Row(
        children: [
          ChoiceChip(
            label: const Text('장학'),
            selected: true,
            onSelected: (_) {},
          ),
          ChoiceChip(
            label: const Text('학사'),
            selected: false,
            onSelected: (_) {},
          ),
        ],
      ),
    );
    TextStyle label(String s) =>
        DefaultTextStyle.of(tester.element(findText(s))).style;

    for (final chip in [0, 1]) {
      final box = _box(find.byType(ChoiceChip).at(chip));
      expect(tester.getSize(box).height, greaterThanOrEqualTo(44));
    }
    expect(label('장학').color, Colors.white);
    expect(label('학사').color, AppColors.body);
    for (final s in ['장학', '학사']) {
      expect(label(s).fontSize, 13.5);
      expect(label(s).fontWeight, FontWeight.w600);
    }
  });

  testWidgets('버튼: 높이 52 이상, 주 버튼은 남색, 보조 버튼은 남색 테두리', (tester) async {
    await _pump(
      tester,
      Column(
        children: [
          FilledButton(onPressed: () {}, child: const Text('저장')),
          OutlinedButton(onPressed: () {}, child: const Text('취소')),
        ],
      ),
    );
    final filled = _box(find.byType(FilledButton));
    final outlined = _box(find.byType(OutlinedButton));
    expect(tester.getSize(filled).height, greaterThanOrEqualTo(52));
    expect(tester.getSize(outlined).height, greaterThanOrEqualTo(52));
    expect(tester.widget<Material>(filled).color, AppColors.navy);
    expect(tester.widget<Material>(outlined).color, Colors.white);
    final shape =
        tester.widget<Material>(outlined).shape! as RoundedRectangleBorder;
    expect(shape.side.color, AppColors.navy);
  });

  testWidgets('입력 칸: 높이 48, 글자를 키우면 칸도 같이 커진다', (tester) async {
    await _pump(tester, const TextField());
    expect(tester.getSize(find.byType(TextField)).height, 48);

    await _pump(
      tester,
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(2)),
        child: TextField(),
      ),
    );
    expect(tester.getSize(find.byType(TextField)).height, greaterThan(48));
  });

  testWidgets('아래 탭 막대: 높이 64, 고른 탭만 굵은 남색 글자', (tester) async {
    await _pump(
      tester,
      const SizedBox(),
      bottom: NavigationBar(
        destinations: const [
          NavigationDestination(icon: Icon(Icons.article), label: '공지'),
          NavigationDestination(icon: Icon(Icons.event), label: '일정'),
          NavigationDestination(icon: Icon(Icons.person), label: '내 조건'),
        ],
      ),
    );
    expect(tester.getSize(find.byType(NavigationBar)).height, 64);
    final on = tester.widget<Text>(findText('공지')).style!;
    final off = tester.widget<Text>(findText('내 조건')).style!;
    expect((on.color, on.fontWeight), (AppColors.navy, FontWeight.w700));
    expect((off.color, off.fontWeight), (AppColors.muted, FontWeight.w400));
  });
}
