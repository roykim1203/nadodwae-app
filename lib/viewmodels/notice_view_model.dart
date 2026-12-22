// ViewModel — 화면 여러 개가 같이 보는 상태(SSOT). 화면은 읽기만, 바꾸기는 여기 메서드로.
//   목록 화면: noticesFuture(4상태, 최신 날짜순) · judgementOf(판정) · dDay
//   상세 화면: isFavorite · toggleFavorite
import 'package:flutter/foundation.dart';

import '../config.dart';
import '../data/notice_repository.dart';
import '../logic/judge.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/notice.dart';
import '../models/profile.dart';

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
  NoticeViewModel(this._repo, {DemoState? demoState, this.fixedToday})
    : _demoState = demoState ?? DemoState.fromName(demoStateFromDefine) {
    load();
  }

  final NoticeRepository _repo;

  /// 테스트에서만 날짜를 고정한다. 앱에서는 null이라 진짜 오늘을 쓴다
  final DateTime? fixedToday;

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
    // 세 가지를 한꺼번에 읽는다. 하나라도 실패하면 틀린 판정 대신 오류 화면을 보여 준다
    late List<Notice> notices;
    await Future.wait([
      _repo.fetchNotices().then((v) => notices = v),
      _repo.fetchDetails().then((v) => _details = {for (final d in v) d.id: d}),
      _repo.fetchConditions().then((v) => _conditions = v),
    ]);
    // 최신 날짜순. 같은 날이면 번호가 큰(나중에 올라온) 공지가 위, 날짜가 없으면 맨 아래
    return notices..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  }

  // ── 판정 (규칙은 logic/judge.dart 한 곳에만 있다) ──
  Map<int, Detail> _details = const {};
  List<Condition> _conditions = const [];

  Detail? detailOf(Notice notice) => _details[notice.id];

  Judgement judgementOf(Notice notice, Profile profile) =>
      judge(notice, detailOf(notice), _conditions, profile, _today);

  DDay? dDay(Notice notice) => dDayOf(detailOf(notice), _today);

  DateTime get _today => fixedToday ?? DateTime.now();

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
