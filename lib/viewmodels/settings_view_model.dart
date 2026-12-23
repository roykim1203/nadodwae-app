// 설정 상태 — 움직임 줄이기 · 알림 설정(GET · PATCH /settings)
import 'package:flutter/foundation.dart';

import '../data/notice_repository.dart';
import '../models/alert_settings.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._repo) {
    load();
  }

  final NoticeRepository _repo;

  /// 내 조건을 이 휴대폰에만 저장하나
  bool get savesOnPhone => _repo.savesOnPhone;

  /// 내 조건 · 지원 예정 · 알림 설정을 저장한 곳에서 지운다 (화면은 reload.dart의 resetMine)
  Future<void> resetSaved() => _repo.resetMine();

  /// 기기 설정을 바꾸지 않고도 앱 안에서 움직임을 끄는 스위치
  bool _forceReduceMotion = false;
  bool get forceReduceMotion => _forceReduceMotion;
  void setForceReduceMotion(bool v) {
    _forceReduceMotion = v;
    notifyListeners();
  }

  // ── 알림 설정 ──
  AlertSettings _alerts = const AlertSettings(); // 화면에 보이는 값
  AlertSettings get alerts => _alerts;
  AlertSettings _saved = const AlertSettings(); // 서버에 저장된 값
  int _saves = 0;

  /// 마지막 저장이 실패했으면 true
  bool _saveFailed = false;
  bool get saveFailed => _saveFailed;

  /// 저장된 값을 한 번이라도 읽었나. 그 전의 [alerts]는 기본값일 뿐이다
  bool _loaded = false;
  bool get loaded => _loaded;

  /// 못 읽으면 기본값으로 둔다. 설정 탭을 열 때 다시 읽는다
  Future<void> load() async {
    final saves = _saves;
    try {
      _saved = await _repo.fetchSettings();
    } catch (_) {
      return;
    }
    if (saves == _saves) _alerts = _saved; // 읽는 사이에 누른 스위치를 되돌리지 않는다
    _saveFailed = false;
    _loaded = true;
    notifyListeners();
  }

  /// 스위치를 먼저 바꾸고 저장한다. 실패하면 서버에 저장된 값으로 되돌린다
  Future<void> setAlerts(AlertSettings next) async {
    final save = ++_saves;
    _alerts = next;
    _saveFailed = false;
    notifyListeners();
    var failed = false;
    try {
      _saved = await _repo.saveSettings(next);
      _loaded = true;
    } catch (_) {
      failed = true;
    }
    if (save != _saves) return; // 그사이 또 눌렀으면 마지막 결과만 본다
    _alerts = _saved;
    _saveFailed = failed;
    notifyListeners();
  }
}
