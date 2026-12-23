// 앱 시작점 — Provider로 상태를 앱 맨 위에 한 번 올려 두고, 화면들이 같이 쓴다.
//
// 화면 5개 + 설정 (요구: 5개 이어짐, 3개 이상 실제 동작) — 모두 동작한다. 1 · 3 · 4와 설정은 아래 탭(HomeTabs)에 있다
//   1 목록     NoticeListScreen   — GET + FutureBuilder 4상태 + 판정 배지
//   2 상세     NoticeDetailScreen — 판정 결과 · 조건 줄 · 원문 근거, AI 조건 후보
//   3 내 조건   ProfileFormScreen  — Form 검증 + PATCH /profile → 다시 판정
//   4 일정     ScheduleScreen     — 마감 · 일정 달력 + 지원 예정(GET · POST · DELETE /plans)
//   5 받은 알림 AlertsScreen       — 마감 7일 이내 · 새 공지 · 판정 바뀜, 공지 화면의 종에서 연다
//   시작       StartGate          — 앱을 새로 켤 때 "나도 돼?", 최신 공지를 확인하면 체크로 바뀌며 열린다
//   설정       SettingsScreen     — 알림 설정(PATCH /settings) · 움직임 줄이기 · 다시 불러오기 · 시연 도구 · 출처
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'config.dart';
import 'data/device_bridge.dart';
import 'data/memory_notice_repository.dart';
import 'data/notice_repository.dart';
import 'screens/home_tabs.dart';
import 'screens/start_screen.dart';
import 'theme.dart';
import 'viewmodels/alert_view_model.dart';
import 'viewmodels/notice_view_model.dart';
import 'viewmodels/plan_view_model.dart';
import 'viewmodels/profile_view_model.dart';
import 'viewmodels/reminder_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'viewmodels/tab_view_model.dart';

void main() {
  // 기본은 json-server. 데모 모드(--dart-define=DEMO=true)만 메모리 목록과 최신 공지 자료를 쓴다.
  // 화면 코드는 어느 쪽인지 모른다 — Repository를 바꿔 끼우기만 하면 된다.
  final device = DeviceBridge();
  final NoticeRepository repository = demoMode
      ? MemoryNoticeRepository(device: device, client: http.Client())
      : HttpNoticeRepository();
  runApp(AppRoot(repository: repository, device: device));
}

/// Provider를 앱 위에 올린다. 테스트에서는 repository에 가짜를 넣는다.
class AppRoot extends StatelessWidget {
  const AppRoot({
    super.key,
    required this.repository,
    this.demoState,
    this.today,
    this.device,
  });

  final NoticeRepository repository;
  final DemoState? demoState;
  final DateTime? today; // 테스트에서만 고정한다
  final DeviceBridge? device; // 기기 기능. 테스트에서는 가짜를 넣는다

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => device ?? DeviceBridge()),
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
        // 화면이 찾지 않아도 앱을 켜자마자 예약을 맞추게 바로 만든다
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => ReminderViewModel(
            context.read(),
            context.read(),
            context.read(),
            context.read(),
            context.read(),
          ),
        ),
      ],
      child: const FinalStarterApp(),
    );
  }
}

class FinalStarterApp extends StatelessWidget {
  const FinalStarterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '나도돼',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const StartGate(child: HomeTabs()),
      // 상세와 받은 알림은 Navigator.push(motionRoute)로 위에 쌓는다 (오른쪽에서 밀려 들어온다)
    );
  }
}
