// 마감 알림 — 공지 · 내 조건 · 지원 예정 · 스위치가 바뀌거나 앱을 켤 때 휴대폰의 예약을 다시 맞춘다.
//   무엇을 언제 알릴지는 logic/reminders.dart, 실제 예약은 data/device_bridge.dart(아이폰에서만)
import 'package:flutter/foundation.dart';

import '../data/device_bridge.dart';
import '../logic/reminders.dart';
import 'notice_view_model.dart';
import 'plan_view_model.dart';
import 'profile_view_model.dart';
import 'settings_view_model.dart';

class ReminderViewModel extends ChangeNotifier {
  ReminderViewModel(
    this._device,
    this._notices,
    this._profile,
    this._plans,
    this._settings,
  ) {
    if (!supported) return;
    for (final vm in _sources) {
      vm.addListener(_update);
    }
  }

  final DeviceBridge _device;
  final NoticeViewModel _notices;
  final ProfileViewModel _profile;
  final PlanViewModel _plans;
  final SettingsViewModel _settings;
  List<ChangeNotifier> get _sources => [_notices, _profile, _plans, _settings];

  /// 이 기기에서 마감 알림을 받을 수 있나 (아이폰 앱만)
  bool get supported => _device.isIphone;

  /// 알림 권한을 거절해서 켜지 못했다
  bool _denied = false;
  bool get denied => _denied;

  /// "마감 알림 받기" 스위치. 켤 때 권한을 묻고, 거절하면 켜지 않는다
  Future<void> turn({required bool on}) async {
    if (on && !await _allowed()) return;
    await _settings.setAlerts(_settings.alerts.copyWith(deadlineAlert: on));
  }

  /// 시연: 10초 뒤에 알림을 보낸다. 권한이 없으면 false
  Future<bool> sendTest() async =>
      await _allowed() &&
      await _device.testNotification('내일 마감 · 알림 예시', '설정의 시연 도구에서 보낸 알림이에요');

  Future<bool> _allowed() async {
    final allowed = await _device.requestNotifications();
    _denied = !allowed;
    if (!_disposed) notifyListeners();
    return allowed;
  }

  // ── 다시 예약하기 ──
  List<Reminder>? _wanted; // 지금 예약돼 있어야 할 알림. 아직 모르면 null
  List<Reminder>? _done; // 휴대폰에 마지막으로 예약한 알림
  bool _sending = false;

  void _update() {
    // 다 읽기 전에는 건드리지 않는다. 읽는 사이에 앱을 꺼도 예전 예약이 남아 있게
    if (!_settings.loaded) return;
    if (!_settings.alerts.deadlineAlert) {
      _wanted = const []; // 끄면 예약을 지운다
    } else {
      final profile = _profile.profile;
      if (_notices.notices.isEmpty || profile == null || _plans.plans == null) {
        return;
      }
      _wanted = remindersOf([
        for (final n in _notices.notices)
          if (_notices.deadlineOf(n) case final deadline?)
            (
              notice: n,
              deadline: deadline,
              verdict: _notices.judgementOf(n, profile).verdict,
              planned: _plans.contains(n.id),
            ),
      ], _notices.now);
    }
    _send();
  }

  /// 한 번에 하나씩, 마지막 것으로 맞춘다. 겹쳐 보내면 끈 뒤에 예전 예약이 다시 들어갈 수 있다
  Future<void> _send() async {
    if (_sending) return;
    _sending = true;
    while (!listEquals(_wanted, _done)) {
      final next = _wanted!;
      if (!await _device.schedule(next)) break; // 못 했으면 다음에 바뀔 때 다시 한다
      _done = next;
    }
    _sending = false;
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    if (supported) {
      for (final vm in _sources) {
        vm.removeListener(_update);
      }
    }
    super.dispose();
  }
}
