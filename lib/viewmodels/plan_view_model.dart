// 지원 예정 상태 — 상세의 "담기" 버튼과 지원 예정 화면이 같은 값을 보도록 한 곳에 둔다.
import 'package:flutter/foundation.dart';

import '../data/notice_repository.dart';
import '../models/plan.dart';

class PlanViewModel extends ChangeNotifier {
  PlanViewModel(this._repo) {
    load();
  }

  final NoticeRepository _repo;

  /// 담아 둔 공지. 아직 읽지 못했으면 null
  List<Plan>? _plans;
  List<Plan>? get plans => _plans;

  Object? _error;
  Object? get error => _error;

  final _busy = <int>{}; // 서버 답을 기다리는 공지. 연달아 눌러도 두 번 담지 않는다

  bool contains(int noticeId) => _planOf(noticeId) != null;

  Plan? _planOf(int noticeId) {
    for (final p in _plans ?? const <Plan>[]) {
      if (p.noticeId == noticeId) return p;
    }
    return null;
  }

  /// 서버에서 읽기 (처음 · 다시 시도)
  Future<void> load() async {
    _error = null;
    notifyListeners();
    try {
      _plans = await _repo.fetchPlans();
    } catch (e) {
      _error = e;
    }
    notifyListeners();
  }

  /// 담겨 있으면 빼고, 없으면 담는다. 화면을 먼저 바꾸고, 서버가 실패하면 되돌린 뒤 오류를 넘긴다
  Future<void> toggle(int noticeId) async {
    if (!_busy.add(noticeId)) return;
    try {
      if (_plans == null) {
        await load(); // 무엇이 담겨 있는지 모르면 두 번 담을 수 있어서 먼저 읽는다
        if (_plans == null) throw Exception('지원 예정을 읽지 못했습니다');
        if (contains(noticeId)) return; // 이미 담겨 있었다
      }
      final plan = _planOf(noticeId);
      plan == null ? await _add(noticeId) : await _remove(plan);
    } finally {
      _busy.remove(noticeId);
    }
  }

  Future<void> _add(int noticeId) async {
    final waiting = Plan(id: 0, noticeId: noticeId); // 서버가 번호를 주기 전까지만 쓴다
    _set([..._plans!, waiting]);
    try {
      final saved = await _repo.addPlan(noticeId);
      _set([for (final p in _plans!) p == waiting ? saved : p]);
    } catch (_) {
      _set([
        for (final p in _plans!)
          if (p != waiting) p,
      ]);
      rethrow;
    }
  }

  Future<void> _remove(Plan plan) async {
    _set([
      for (final p in _plans!)
        if (p != plan) p,
    ]);
    try {
      await _repo.removePlan(plan.id);
    } catch (_) {
      _set([..._plans!, plan]);
      rethrow;
    }
  }

  void _set(List<Plan> plans) {
    _plans = plans;
    notifyListeners();
  }
}
