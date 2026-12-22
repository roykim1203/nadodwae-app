// 앱 설정 상태 — 움직임 줄이기
import 'package:flutter/foundation.dart';

class SettingsViewModel extends ChangeNotifier {
  /// 기기 설정을 바꾸지 않고도 앱 안에서 움직임을 끄는 스위치
  bool _forceReduceMotion = false;
  bool get forceReduceMotion => _forceReduceMotion;
  void setForceReduceMotion(bool v) {
    _forceReduceMotion = v;
    notifyListeners();
  }
}
