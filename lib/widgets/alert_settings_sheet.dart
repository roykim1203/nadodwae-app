// 알림 설정 시트 — 받은 알림 오른쪽 위에서 연다. 스위치 2개를 GET · PATCH /settings로 읽고 쓴다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/alert_settings.dart';
import '../theme.dart';
import '../viewmodels/settings_view_model.dart';
import 'sheet_parts.dart';

Future<void> showAlertSettings(BuildContext context) {
  context.read<SettingsViewModel>().load(); // 앱을 켤 때 못 읽었을 수 있어서 다시 읽는다
  return showAppSheet(context, title: '알림 설정', body: const _AlertSettings());
}

class _AlertSettings extends StatelessWidget {
  const _AlertSettings();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final now = vm.alerts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetSwitch(
          title: '안 되는 공지는 알리지 않기',
          note: '미해당 · 마감 · 다른 전공인 새 공지는 배너와 받은 알림에서 빼요. 판정이 바뀐 공지는 그대로 알려요.',
          value: now.onlyEligible,
          onChanged: (v) => vm.setAlerts(
            AlertSettings(onlyEligible: v, hideHiring: now.hideHiring),
          ),
        ),
        SheetSwitch(
          title: '교원 채용 공고 숨기기',
          note: '공지 목록과 알림 모두에서 숨겨요.',
          value: now.hideHiring,
          onChanged: (v) => vm.setAlerts(
            AlertSettings(onlyEligible: now.onlyEligible, hideHiring: v),
          ),
        ),
        // 스낵바는 시트에 가려지므로 여기에 바로 보여 준다
        if (vm.saveFailed)
          Semantics(
            liveRegion: true,
            child: const Text(
              '저장하지 못해서 되돌렸어요 · 서버를 확인하고 다시 눌러 주세요.',
              style: TextStyle(fontSize: 12.5, color: AppColors.error),
            ),
          ),
      ],
    );
  }
}
