// ViewModel — 화면 여러 개가 같이 보는 상태(SSOT). 화면은 읽기만, 바꾸기는 여기 메서드로.
//   목록 화면: noticesFuture(4상태, 최신 날짜순)
//   상세 화면: isFavorite · toggleFavorite
import 'package:flutter/foundation.dart';

import '../config.dart';
import '../data/notice_repository.dart';
import '../models/notice.dart';

/// 로딩·오류·빈 상태를 일부러 보기 위한 데모 스위치
enum DemoState {
  normal('정상'),
  slow('느리게(3초 로딩)'),
  error('오류 내기'),
  empty('빈 목록');

  const DemoState(this.label);
  final String label;

  static DemoState fromName(String name) => DemoState.values.firstWhere(
    (s) => s.name == name,
    orElse: () => DemoState.normal,
  );
}

class NoticeViewModel extends ChangeNotifier {
  NoticeViewModel(this._repo, {DemoState? demoState})
    : _demoState = demoState ?? DemoState.fromName(demoStateFromDefine) {
    load();
  }

  final NoticeRepository _repo;

  // ── 목록 (FutureBuilder가 이 Future 하나를 지켜본다) ──
  // 주의: build() 안에서 Future를 새로 만들면 다시 그릴 때마다 요청이 또 나간다.
  //       그래서 Future는 여기서 만들어 두고, 화면은 받아서 보기만 한다.
  late Future<List<Notice>> _noticesFuture;
  Future<List<Notice>> get noticesFuture => _noticesFuture;

  /// 서버에서 다시 읽기 (처음 · 새로고침 · 다시 시도)
  void load() {
    _noticesFuture = _fetchWithDemo();
    notifyListeners();
  }

  Future<List<Notice>> _fetchWithDemo() async {
    switch (_demoState) {
      case DemoState.slow:
        await Future<void>.delayed(const Duration(seconds: 3));
      case DemoState.error:
        await Future<void>.delayed(const Duration(milliseconds: 300));
        throw Exception('데모: 일부러 낸 오류입니다 (왼쪽 위 메뉴 → 데모 상태 → 정상)');
      case DemoState.empty:
        return const [];
      case DemoState.normal:
        break;
    }
    // 최신 날짜순. 같은 날이면 번호가 큰(나중에 올라온) 공지가 위, 날짜가 없으면 맨 아래
    return [...await _repo.fetchNotices()]..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  }

  // ── 데모 상태 ──
  DemoState _demoState;
  DemoState get demoState => _demoState;
  void setDemoState(DemoState s) {
    _demoState = s;
    load();
  }

  // ── 즐겨찾기 (메모리에만 둔다) ──
  final Set<int> _favorites = {};
  bool isFavorite(int id) => _favorites.contains(id);
  int get favoriteCount => _favorites.length;

  void toggleFavorite(int id) {
    if (!_favorites.remove(id)) _favorites.add(id);
    notifyListeners(); // 이 한 줄로 보고 있는 화면이 다시 그려진다
  }
}
