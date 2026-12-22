// 앱 시작점 — Provider로 상태를 앱 맨 위에 한 번 올려 두고, 화면들이 같이 쓴다.
//
// 화면 5개 (요구: 5개 이어짐, 3개 이상 실제 동작). 1 · 3 · 4는 아래 탭(HomeTabs)에 있다
//   1 목록   NoticeListScreen   — GET + FutureBuilder 4상태 + 판정 배지 (동작)
//   2 상세   NoticeDetailScreen — 판정 결과 · 조건 줄 · 원문 근거 + Hero 전환 (동작)
//   3 내 조건 ProfileFormScreen  — Form 검증 + PATCH /profile → 다시 판정 (동작)
//   4 지원 예정 PlansScreen       — GET · POST · DELETE /plans, 마감 가까운 순 (동작)
//   5 받은 알림 AlertsScreen      — 마감 7일 이내 · 새 공지 · 판정 바뀜, PATCH /settings (동작, 공지 화면의 종)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'data/memory_notice_repository.dart';
import 'data/notice_repository.dart';
import 'screens/home_tabs.dart';
import 'screens/todo_screen.dart';
import 'theme.dart';
import 'viewmodels/alert_view_model.dart';
import 'viewmodels/notice_view_model.dart';
import 'viewmodels/plan_view_model.dart';
import 'viewmodels/profile_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'viewmodels/tab_view_model.dart';

void main() {
  // 기본은 json-server. 데모 사이트(--dart-define=DEMO=true)만 메모리 목록을 쓴다.
  // 화면 코드는 어느 쪽인지 모른다 — Repository를 바꿔 끼우기만 하면 된다.
  final NoticeRepository repository = demoMode
      ? MemoryNoticeRepository()
      : HttpNoticeRepository();
  runApp(AppRoot(repository: repository));
}

/// Provider를 앱 위에 올린다. 테스트에서는 repository에 가짜를 넣는다.
class AppRoot extends StatelessWidget {
  const AppRoot({
    super.key,
    required this.repository,
    this.demoState,
    this.today,
  });

  final NoticeRepository repository;
  final DemoState? demoState;
  final DateTime? today; // 테스트에서만 고정한다

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => NoticeViewModel(
            repository,
            demoState: demoState,
            fixedToday: today,
          ),
        ),
        ChangeNotifierProvider(create: (_) => ProfileViewModel(repository)),
        ChangeNotifierProvider(create: (_) => PlanViewModel(repository)),
        ChangeNotifierProvider(create: (_) => SettingsViewModel(repository)),
        ChangeNotifierProvider(create: (_) => TabViewModel()),
        // 공지 · 내 조건 · 설정을 같이 보므로 셋보다 뒤에 둔다
        ChangeNotifierProvider(
          create: (context) =>
              AlertViewModel(context.read(), context.read(), context.read()),
        ),
      ],
      child: const FinalStarterApp(),
    );
  }
}

class AppRoutes {
  static const home = '/';
  static const screen4 = '/screen4';
  static const screen5 = '/screen5';
}

class FinalStarterApp extends StatelessWidget {
  const FinalStarterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '나도돼',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: AppRoutes.home,
      // 상세는 데이터(Notice)를 넘기고 Hero를 쓰므로 Navigator.push(motionRoute)로 연다.
      routes: {
        AppRoutes.home: (_) => const HomeTabs(),
        AppRoutes.screen4: (_) => const TodoScreen(
          number: 4,
          hint: '예: 결과 · 통계 · 지도 화면 (중간고사 화면 흐름에서 가져오기)',
        ),
        AppRoutes.screen5: (_) =>
            const TodoScreen(number: 5, hint: '예: 설정 · 내 정보 · 온보딩 화면'),
      },
    );
  }
}
