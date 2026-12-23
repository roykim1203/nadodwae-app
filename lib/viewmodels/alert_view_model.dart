// 알림 상태 — 새 공지 배너 · 받은 알림 · 읽지 않은 수. 앱 메모리에만 두고, 앱을 다시 켜면 비워진다.
//   새 공지를 찾고 판정이 바뀐 것을 비교하는 일은 NoticeViewModel, 무엇을 알릴지는 logic/alerts.dart
import 'package:flutter/foundation.dart';

import '../logic/alerts.dart';
import '../logic/judge.dart';
import '../models/notice.dart';
import 'notice_view_model.dart';
import 'profile_view_model.dart';
import 'settings_view_model.dart';

enum AlertKind {
  arrival('새 공지'),
  changed('판정 바뀜');

  const AlertKind(this.label);
  final String label;
}

/// 받은 알림 하나
class NoticeAlert {
  const NoticeAlert(this.no, this.kind, this.notice, this.at, {this.from});

  final int no; // 도착 순서. 읽었는지 기억하는 데 쓴다
  final AlertKind kind;
  final Notice notice;
  final DateTime at;
  final Verdict? from; // 판정 바뀜: 이전 판정
}

class AlertViewModel extends ChangeNotifier {
  AlertViewModel(this._notices, this._profile, this._settings) {
    _notices.addListener(_collect);
    _profile.addListener(_collect);
    _settings.addListener(notifyListeners); // 채용 숨기기를 바꾸면 바로 다시 거른다
  }

  final NoticeViewModel _notices;
  final ProfileViewModel _profile;
  final SettingsViewModel _settings;

  int _handled = 0; // NoticeViewModel.arrivals 중 여기까지 처리했다
  List<VerdictChange> _handledChanges = const [];

  // ── 배너 ──
  List<Notice> _banner = const [];

  /// 배너에 띄울 새 공지 (한꺼번에 여러 건이면 최신이 앞). 비어 있으면 배너가 없다
  List<Notice> get banner => [
    for (final n in _banner)
      if (_shows(n)) n,
  ];

  /// 배너가 새로 뜰 때마다 커지는 번호. 같은 공지가 또 와도 다시 내려오게 한다
  int _bannerNo = 0;
  int get bannerNo => _bannerNo;

  /// 배너를 다 보여 줬다 (목록의 카드로 합쳐졌거나 접혔다)
  void closeBanner() {
    if (_banner.isEmpty) return;
    _banner = const [];
    notifyListeners();
  }

  /// 새 공지의 상세를 열었다: 새 공지 표시를 지우고, 그 공지의 "새 공지" 알림을 읽은 것으로 한다.
  /// 배너가 아직 기다리고 있으면(다른 탭에서 열었을 때) 이미 읽은 공지는 뺀다
  void openNotice(Notice notice) {
    _banner = [
      for (final n in _banner)
        if (n.id != notice.id) n,
    ];
    for (final a in _alerts) {
      if (a.kind == AlertKind.arrival && a.notice.id == notice.id) {
        _unread.remove(a.no);
      }
    }
    _notices.markRead(notice);
    notifyListeners();
  }

  // ── 받은 알림 ──
  List<NoticeAlert> _alerts = const [];

  /// 최신이 위
  List<NoticeAlert> get alerts => [
    for (final a in _alerts)
      if (_shows(a.notice)) a,
  ];

  final _unread = <int>{};
  int _no = 0;

  /// 읽지 않은 알림의 번호
  Set<int> get unread => {
    for (final a in alerts)
      if (_unread.contains(a.no)) a.no,
  };

  /// 받은 알림 화면을 열면 모두 읽은 것으로 한다
  void markAllRead() {
    _unread.removeAll(unread);
    _banner = const [];
    notifyListeners();
  }

  /// "교원 채용 공고 숨기기"는 목록처럼 알림에서도 가리기만 한다. 끄면 다시 보인다
  bool _shows(Notice n) => !_settings.alerts.hideHiring || !n.isHiring;

  /// 새 공지와 바뀐 판정을 알림으로 옮긴다
  void _collect() {
    final profile = _profile.profile;
    if (profile == null) return; // 판정하려면 내 조건이 필요하다. 읽으면 다시 불린다

    final arrivals = _notices.arrivals.sublist(_handled);
    _handled += arrivals.length;
    final announced = [
      for (final n in arrivals)
        if (shouldAnnounce(
          _notices.judgementOf(n, profile).verdict,
          onlyEligible: _settings.alerts.onlyEligible,
        ))
          n,
    ];
    final changes = identical(_notices.changes, _handledChanges)
        ? const <VerdictChange>[]
        : _notices.changes;
    _handledChanges = _notices.changes;
    if (announced.isEmpty && changes.isEmpty) return;

    // 목록과 같은 순서로 보이게 뒤에서부터 맨 위에 쌓는다
    for (final n in announced.reversed) {
      _add(AlertKind.arrival, n);
    }
    for (final c in changes.reversed) {
      _add(AlertKind.changed, c.notice, from: c.from);
    }
    if (announced.isNotEmpty) {
      _banner = announced;
      _bannerNo++;
    }
    notifyListeners();
  }

  /// 같은 공지의 같은 알림은 최신 하나만 남긴다
  void _add(AlertKind kind, Notice notice, {Verdict? from}) {
    _unread.add(++_no);
    _alerts = [
      NoticeAlert(_no, kind, notice, _notices.now, from: from),
      for (final a in _alerts)
        if (a.kind != kind || a.notice.id != notice.id) a,
    ];
  }

  @override
  void dispose() {
    _notices.removeListener(_collect);
    _profile.removeListener(_collect);
    _settings.removeListener(notifyListeners);
    super.dispose();
  }
}
