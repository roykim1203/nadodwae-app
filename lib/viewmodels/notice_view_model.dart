// ViewModel — 화면 여러 개가 같이 보는 상태(SSOT). 화면은 읽기만, 바꾸기는 여기 메서드로.
//   목록 화면: noticesFuture(4상태, 최신 날짜순) · judgementOf(판정) · dDay · isNew
//   새 공지: checkNew(주기마다) → arrivals → AlertViewModel이 배너와 받은 알림으로 알린다
//   내 조건 화면: noticesUsing · compareVerdicts(저장 전후 비교 → changes)
//   상세 화면: judgementOf(조건 줄까지) · detailOf(기간 · 방법 · 근거) · dDay
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config.dart';
import '../data/notice_repository.dart';
import '../logic/alerts.dart';
import '../logic/deadline.dart';
import '../logic/feed.dart';
import '../logic/judge.dart';
import '../logic/scope.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/notice.dart';
import '../models/period.dart';
import '../models/profile.dart';

/// 로딩·오류·빈 상태를 일부러 보기 위한 데모 스위치
enum DemoState {
  normal('정상'),
  slow('로딩'),
  error('오류'),
  empty('빈 목록');

  const DemoState(this.label);
  final String label;

  static DemoState fromName(String name) => DemoState.values.firstWhere(
    (s) => s.name == name,
    orElse: () => DemoState.normal,
  );
}

/// 서버에서 한 번에 읽는 세 가지
typedef _Fetched = ({
  List<Notice> notices,
  List<Detail> details,
  List<Condition> conditions,
});

class NoticeViewModel extends ChangeNotifier {
  NoticeViewModel(this._repo, {DemoState? demoState, this.fixedToday})
    : _demoState = demoState ?? DemoState.fromName(demoStateFromDefine) {
    load();
    firstCheck = _noticesFuture.then(
      (_) => (_repo.feedCheck?.state ?? FeedState.latest) == FeedState.latest,
      onError: (_) => false,
    );
    _poll = Timer.periodic(
      const Duration(seconds: pollSeconds),
      (_) => checkNew(),
    );
  }

  /// 앱을 켜고 처음 한 확인의 결과. 최신 공지를 확인했으면 true, 못 했으면 false (시작 화면이 기다린다)
  late final Future<bool> firstCheck;

  /// 언제 최신 공지를 확인했는지. json-server를 쓰면 null이라 보이지 않는다
  String? get feedText => switch (_repo.feedCheck) {
    final check? => feedCheckText(check),
    null => null,
  };

  final NoticeRepository _repo;
  late final Timer _poll;
  bool _disposed = false;

  @override
  void dispose() {
    _poll.cancel();
    _disposed = true;
    super.dispose();
  }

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

  int _version = 0; // 다시 읽을 때마다 커진다. 그 전에 시작한 요청의 결과는 쓰지 않는다

  Future<List<Notice>> _fetchWithDemo() async {
    final version = ++_version;
    _notices = const []; // 읽는 동안에는 비교할 공지가 없다
    switch (_demoState) {
      case DemoState.slow:
        await Future<void>.delayed(const Duration(seconds: 3));
      case DemoState.error:
        await Future<void>.delayed(const Duration(milliseconds: 300));
        throw Exception('데모: 일부러 낸 오류입니다 (설정 탭 → 시연 도구 → 정상)');
      case DemoState.empty:
        return const [];
      case DemoState.normal:
        break;
    }
    // 최신 공지를 먼저 받는다. 너무 오래 걸리면 저장된 공지를 먼저 보이고, 받는 대로 바꾼다
    final refresh = _repo.refresh();
    var slow = false;
    await refresh.timeout(latestWait, onTimeout: () => slow = true);
    final fetched = await _fetchAll();
    final seen = await _repo.fetchSeen();
    if (!_disposed && version == _version) {
      _seen ??= seen; // 앱을 껐다 켜도 지난번에 본 번호를 안다
      _apply(fetched);
      notifyListeners(); // 공지 수를 보여 주는 내 조건 탭도 다시 그린다
      if (slow) {
        unawaited(
          refresh.then((_) {
            if (!_disposed && version == _version) _checkOnce(refresh: false);
          }),
        );
      }
    }
    return fetched.notices;
  }

  /// 세 가지를 한꺼번에 읽는다. 하나라도 실패하면 틀린 판정 대신 오류를 낸다
  Future<_Fetched> _fetchAll() async {
    late List<Notice> notices;
    late List<Detail> details;
    late List<Condition> conditions;
    await Future.wait([
      _repo.fetchNotices().then((v) => notices = v),
      _repo.fetchDetails().then((v) => details = v),
      _repo.fetchConditions().then((v) => conditions = v),
    ]);
    // 최신 날짜순. 같은 날이면 번호가 큰(나중에 올라온) 공지가 위, 날짜가 없으면 맨 아래
    notices.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    return (notices: notices, details: details, conditions: conditions);
  }

  /// 읽은 것을 화면이 볼 값으로 바꾸고, 처음 보는 공지를 [arrivals]에 더한다
  void _apply(_Fetched fetched) {
    _notices = fetched.notices;
    _details = {for (final d in fetched.details) d.id: d};
    _conditions = fetched.conditions;
    _changes = const []; // 새로 읽으면 "방금 바뀐 공지"는 제자리 묶음으로 간다
    final arrived = firstSeen(_notices, _seen);
    _arrivals = [..._arrivals, ...arrived];
    final ids = [for (final n in arrived) n.id];
    _pinned = _unread = [
      ...ids,
      for (final id in _unread)
        if (!ids.contains(id)) id,
    ];
    final seen = _seen = {...?_seen, for (final n in _notices) n.id};
    unawaited(_repo.saveSeen(seen));
  }

  // ── 새 공지 확인 (앱이 켜져 있는 동안 주기마다) ──
  Set<int>? _seen; // 본 적 있는 공지 번호. 첫 불러오기 전에는 null

  /// 앱을 켠 뒤에 처음 본 공지 (도착한 순서)
  List<Notice> _arrivals = const [];
  List<Notice> get arrivals => _arrivals;

  /// 아직 상세를 열지 않은 새 공지의 번호 (나중에 온 것이 앞). "새 공지" 알약이 붙는다
  List<int> _unread = const [];
  bool isNew(Notice notice) => _unread.contains(notice.id);

  /// 목록 맨 위에 둘 번호: 목록을 읽은 때에 아직 열지 않았던 새 공지.
  /// 그 뒤에 읽어도 보고 있는 목록의 순서는 그대로 두고, 다음에 새로 읽을 때 날짜 순서로 돌아간다
  List<int> _pinned = const [];
  List<int> get pinned => _pinned;

  /// 상세를 열었다
  void markRead(Notice notice) {
    _unread = [
      for (final id in _unread)
        if (id != notice.id) id,
    ];
    notifyListeners();
  }

  Future<void>? _checking;

  /// 목록을 로딩 화면으로 바꾸지 않고 다시 읽는다. 실패하면 조용히 다음 주기를 기다린다
  Future<void> checkNew() => _checkOnce();

  /// [refresh]가 false면 인터넷에서 받지 않고 가진 것만 다시 읽는다
  Future<void> _checkOnce({bool refresh = true}) =>
      _checking ??= _check(refresh).whenComplete(() => _checking = null);

  Future<void> _check(bool refresh) async {
    // 일부러 보고 있는 오류 · 빈 목록을 덮지 않는다
    if (_demoState == DemoState.error || _demoState == DemoState.empty) return;
    final version = _version;
    try {
      if (refresh) await _repo.refresh();
      final fetched = await _fetchAll();
      if (_disposed || version != _version) return;
      _apply(fetched);
    } catch (_) {
      return;
    }
    // 이미 끝난 Future라 FutureBuilder가 로딩을 거치지 않고 바로 새 목록을 그린다
    _noticesFuture = SynchronousFuture(_notices);
    notifyListeners();
  }

  /// 시연: 이 공지를 처음 보는 것으로 치고, 주기마다 하는 확인을 그대로 한 번 한다.
  /// 새 공지로 찾지 못했으면(서버 꺼짐 등) false
  Future<bool> checkAsIfNew(int id) async {
    if (_demoState != DemoState.normal) setDemoState(DemoState.normal);
    try {
      await _noticesFuture;
    } catch (_) {
      return false;
    }
    await _checking; // 이미 하고 있던 확인과 섞이지 않게
    final before = _arrivals.length;
    _seen?.remove(id);
    await _checkOnce(refresh: false);
    return _arrivals.length > before;
  }

  // ── 판정 (규칙은 logic/judge.dart 한 곳에만 있다) ──
  List<Notice> _notices = const [];
  List<Notice> get notices => _notices; // 읽는 중이거나 못 읽었으면 비어 있다
  Map<int, Detail> _details = const {};
  List<Condition> _conditions = const [];

  Detail? detailOf(Notice notice) => _details[notice.id];

  Judgement judgementOf(Notice notice, Profile profile) =>
      judge(notice, detailOf(notice), _conditions, profile, now);

  /// 행사가 끝난 공지인가 (안내 공지의 "행사 종료" 알약)
  bool isEventEnded(Notice notice) => eventEnded(notice, now);

  DDay? dDay(Notice notice) => dDayOf(notice, detailOf(notice), now);

  /// 달력에 넣을 마감일. 모르면 null
  DateTime? deadlineOf(Notice notice) =>
      DateTime.tryParse(periodOf(notice, detailOf(notice)).end);

  /// 신청 기간 (예: 12/28(월) ~ 1/4(월)). 모르면 ""
  String periodTextOf(Notice notice) =>
      periodText(periodOf(notice, detailOf(notice)));

  /// 목록 맨 위 4칸(전체 · 연세대 · GLC · 내 전공) 중 [scope]에서 보여 줄 공지인가
  bool isIn(NoticeScope scope, Notice notice, Profile profile) =>
      inScope(scope, notice, _conditions, profile.major);

  /// 마감까지 남은 날 (지원 예정 · 받은 알림의 순서에 쓴다)
  Due dueOf(Notice notice) =>
      (notice: notice, daysLeft: daysLeftOf(notice, detailOf(notice), now));

  /// 내 조건의 이 칸을 쓰는 공지 수
  int noticesUsing(String profileField) =>
      countNoticesUsing(profileField, _conditions);

  /// 마지막으로 내 조건을 저장했을 때 판정이 바뀐 공지 (마감 가까운 순). 목록을 새로 읽으면 비운다.
  /// 목록의 "방금 바뀐 공지"와 배지, "판정 바뀜" 알림이 같이 쓴다
  List<VerdictChange> _changes = const [];
  List<VerdictChange> get changes => _changes;

  /// 내 조건을 저장한 횟수. 목록이 저장할 때마다 처음 모습("모두", 맨 위)으로 돌아가는 데 쓴다
  int _saves = 0;
  int get saves => _saves;

  /// 저장 전후의 판정을 비교해 [changes]에 남긴다
  void compareVerdicts(Profile before, Profile after) {
    final changes = <int, VerdictChange>{};
    for (final n in _notices) {
      final from = judgementOf(n, before).verdict;
      final to = judgementOf(n, after).verdict;
      if (from != to) changes[n.id] = VerdictChange(n, from: from, to: to);
    }
    _changes = [
      for (final due in sortByDeadline([
        for (final c in changes.values) dueOf(c.notice),
      ]))
        changes[due.notice.id]!,
    ];
    _saves++;
    notifyListeners();
  }

  DateTime get now => fixedToday ?? DateTime.now();

  // ── 데모 상태 ──
  DemoState _demoState;
  DemoState get demoState => _demoState;
  void setDemoState(DemoState s) {
    _demoState = s;
    load();
  }
}
