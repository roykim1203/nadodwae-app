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

/// 설정의 "내 조건 지우기": 저장한 셋을 지우고, 지운 값을 다시 읽어 모든 화면에 보인다.
/// 지우지 못하면 오류를 넘겨 화면이 알리게 한다
Future<void> resetMine(BuildContext context) async {
  final notices = context.read<NoticeViewModel>();
  final profile = context.read<ProfileViewModel>();
  final plans = context.read<PlanViewModel>();
  final settings = context.read<SettingsViewModel>();
  final before = profile.profile;
  await settings.resetSaved();
  await Future.wait([profile.load(), plans.load(), settings.load()]);
  final after = profile.profile;
  if (before != null && after != null) notices.compareVerdicts(before, after);
}
