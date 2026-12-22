// 서버에서 다시 읽기 — 목록을 아래로 당기기 · 다시 시도 · 설정의 "공지 다시 불러오기"가 같이 쓴다.
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'notice_view_model.dart';
import 'plan_view_model.dart';
import 'profile_view_model.dart';
import 'settings_view_model.dart';

/// 판정에는 공지와 내 조건이 모두 필요해서 같이 다시 읽는다
void reloadAll(BuildContext context) {
  context.read<NoticeViewModel>().load();
  context.read<ProfileViewModel>().load();
  context.read<SettingsViewModel>().load();
  // 지원 예정은 이 앱에서만 바뀐다. 앱을 켤 때 못 읽었을 때만 다시 읽는다
  final plans = context.read<PlanViewModel>();
  if (plans.plans == null) plans.load();
}
