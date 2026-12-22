// 아래 탭 3개: 공지 · 지원 예정 · 내 조건. (모양 기준: docs/design.md 5절)
// IndexedStack이 세 화면을 모두 살려 둬서, 탭을 옮겨도 목록의 스크롤과 고른 분류가 남는다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme.dart';
import '../viewmodels/tab_view_model.dart';
import 'notice_list_screen.dart';
import 'plans_screen.dart';
import 'profile_form_screen.dart';

class HomeTabs extends StatefulWidget {
  const HomeTabs({super.key});

  @override
  State<HomeTabs> createState() => _HomeTabsState();
}

class _HomeTabsState extends State<HomeTabs> {
  static const _screens = [
    NoticeListScreen(),
    PlansScreen(),
    ProfileFormScreen(),
  ];

  // 탭마다 따로 둔다. 하나를 같이 쓰면 아이폰에서 상태 표시줄을 눌렀을 때 세 화면이 다 맨 위로 간다
  final _scrolls = [for (final _ in _screens) ScrollController()];

  @override
  void dispose() {
    for (final s in _scrolls) {
      s.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = context.watch<TabViewModel>();
    final index = tabs.current.index;

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          for (final (i, screen) in _screens.indexed)
            // 보이는 탭의 제목만 상세로 날아가게 한다 (숨은 목록에서 날아오지 않게)
            HeroMode(
              enabled: i == index,
              child: PrimaryScrollController(
                controller: _scrolls[i],
                child: screen,
              ),
            ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) {
            FocusManager.instance.primaryFocus?.unfocus(); // 입력하던 키보드를 내린다
            tabs.go(HomeTab.values[i]);
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.notes), label: '공지'),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border),
              label: '지원 예정',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: '내 조건',
            ),
          ],
        ),
      ),
    );
  }
}
