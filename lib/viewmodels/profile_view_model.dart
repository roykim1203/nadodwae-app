// 내 조건 상태 — 목록 · 상세가 같은 내 조건으로 판정하도록 한 곳에 둔다.
// (3단계에서 "내 조건" 화면의 저장을 여기에 붙인다)
import 'package:flutter/foundation.dart';

import '../data/notice_repository.dart';
import '../models/profile.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._repo) {
    load();
  }

  final NoticeRepository _repo;

  /// 아직 읽지 못했으면 null. 다시 읽는 동안에는 전에 읽은 값을 그대로 보여 준다
  Profile? _profile;
  Profile? get profile => _profile;

  Object? _error;
  Object? get error => _error;

  /// 서버에서 읽기 (처음 · 새로고침 · 다시 시도)
  Future<void> load() async {
    _error = null;
    notifyListeners();
    try {
      _profile = await _repo.fetchProfile();
    } catch (e) {
      _error = e;
    }
    notifyListeners();
  }
}
