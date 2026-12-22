// 아래 탭 4개: 공지 · 일정 · 내 조건 · 설정. (모양 기준: docs/design.md 5절)
// IndexedStack이 네 화면을 모두 살려 둬서, 탭을 옮겨도 목록의 스크롤과 고른 분류가 남는다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme.dart';
import '../viewmodels/alert_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import 'notice_list_screen.dart';
import 'profile_form_screen.dart';
import 'schedule_screen.dart';
import 'settings_screen.dart';

class HomeTabs extends StatelessWidget {
  const HomeTabs({super.key});

  static const _screens = [
    NoticeListScreen(),
    ScheduleScreen(),
    ProfileFormScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final tabs = context.watch<TabViewModel>();
    final index = tabs.current.index;
    // 공지 탭에는 종이 있으니, 다른 탭을 볼 때만 점으로 알린다
    final dot =
        tabs.current != HomeTab.notices &&
        context.watch<AlertViewModel>().unread.isNotEmpty;

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          for (final (i, screen) in _screens.indexed)
            PrimaryScrollController(
              controller: tabs.scrolls[HomeTab.values[i]]!,
              child: screen,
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
          destinations: [
            NavigationDestination(
              icon: Badge(
                isLabelVisible: dot,
                backgroundColor: AppColors.navy,
                smallSize: 8,
                child: Icon(Icons.notes, semanticLabel: dot ? '새 알림 있음' : null),
              ),
              label: '공지',
            ),
            const NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              label: '일정',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: '내 조건',
            ),
            const NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              label: '설정',
            ),
          ],
        ),
      ),
    );
  }
}
