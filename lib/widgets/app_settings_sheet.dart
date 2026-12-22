// 앱 설정 시트 — 내 조건 맨 아래 "앱 설정 · 시연 도구"에서 연다. (모양 기준: docs/design.md 5절)
// 움직임 줄이기 · 발표용 시연 도구 · 디자인 출처를 모아 둔다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../theme.dart';
import '../viewmodels/alert_view_model.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/settings_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import 'sheet_parts.dart';

Future<void> showAppSettings(BuildContext context) =>
    showAppSheet(context, title: '앱 설정', body: const _AppSettings());

/// 시연: 시트를 닫고 공지 탭에서, 주기마다 하는 새 공지 확인을 그대로 한 번 한다
Future<void> _arrive(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final vm = context.read<NoticeViewModel>();
  context.read<TabViewModel>().goTop(HomeTab.notices);
  Navigator.of(context).pop();
  final alerts = context.read<AlertViewModel>();
  final bannerNo = alerts.bannerNo;
  final found = await vm.checkAsIfNew(demoArrivalId);
  if (alerts.bannerNo != bannerNo) return; // 배너로 알렸다
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          found
              ? '새 공지 1건이 왔지만 안 되는 공지라 알리지 않았어요'
              : '새 공지를 찾지 못했어요 · 서버를 확인하고 다시 눌러 주세요.',
        ),
      ),
    );
}

class _AppSettings extends StatelessWidget {
  const _AppSettings();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();
    final vm = context.watch<NoticeViewModel>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetSwitch(
          title: '움직임 줄이기',
          note:
              '배지 뒤집기 · 새 공지 배너 · 화면 전환 없이 바로 바꿔요. '
              '기기에서 ‘동작 줄이기’를 켜 두면 이 스위치와 상관없이 움직이지 않아요.',
          value: settings.forceReduceMotion,
          onChanged: settings.setForceReduceMotion,
        ),
        const Divider(height: 24, color: AppColors.bgSoft),
        Semantics(
          header: true,
          child: const Text(
            '시연 도구 · 발표용',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          '누르면 공지 목록으로 가서 보여 줘요. 로딩 · 오류 · 빈 목록은 정상을 고르면 돌아와요.',
          style: sheetNote,
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () => _arrive(context),
          child: const Text('새 공지 도착'),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final state in DemoState.values)
              ChoiceChip(
                label: Text(state.label),
                selected: vm.demoState == state,
                onSelected: (_) {
                  // 목록이 보여야 로딩(3초)을 볼 수 있어서 시트를 닫고 공지 탭으로 간다
                  Navigator.of(context).pop();
                  context.read<TabViewModel>().go(HomeTab.notices);
                  vm.setDemoState(state);
                },
              ),
          ],
        ),
        const Divider(height: 32, color: AppColors.bgSoft),
        const Text(
          '학생 개인 프로젝트 · 학교 공식 앱이 아니에요\n'
          '디자인 참고: 응용정보공학전공 홈페이지 · 글꼴: Paperlogy (SIL OFL 1.1)',
          style: TextStyle(fontSize: 11.5, height: 1.6, color: AppColors.muted),
        ),
      ],
    );
  }
}
