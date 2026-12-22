// 내 조건 상태 — 목록 · 상세 · 내 조건 화면이 같은 값을 보도록 한 곳에 둔다.
import 'package:flutter/foundation.dart';

import '../data/notice_repository.dart';
import '../models/major.dart';
import '../models/profile.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._repo) {
    load();
  }

  final NoticeRepository _repo;

  /// 아직 읽지 못했으면 null. 다시 읽는 동안에는 전에 읽은 값을 그대로 보여 준다
  Profile? _profile;
  Profile? get profile => _profile;

  /// 저장된 값이 바뀔 때마다 1씩 커진다. 내 조건 화면은 이때만 칸을 새로 채워서,
  /// 목록을 새로고침해도 입력하던 글자가 지워지지 않는다
  int _revision = 0;
  int get revision => _revision;

  Object? _error;
  Object? get error => _error;

  /// 서버에서 읽기 (처음 · 새로고침 · 다시 시도)
  Future<void> load() async {
    _error = null;
    notifyListeners();
    try {
      final loaded = await _repo.fetchProfile();
      if (!mapEquals(loaded.toJson(), _profile?.toJson())) _revision++;
      _profile = loaded;
    } catch (e) {
      _error = e;
    }
    notifyListeners();
  }

  /// 저장에 성공해야만 값을 바꾼다. 실패하면 오류를 그대로 넘겨 화면이 알리게 한다
  Future<void> save(Profile next) async {
    _profile = await _repo.saveProfile(next);
    _revision++;
    notifyListeners();
  }

  // ── 전공 목록 (내 조건 화면을 처음 열 때 읽는다) ──
  Future<List<Major>>? _majors;
  Future<List<Major>> get majorsFuture => _majors ??= _repo.fetchMajors();

  void reloadMajors() {
    _majors = _repo.fetchMajors();
    notifyListeners();
  }
}
