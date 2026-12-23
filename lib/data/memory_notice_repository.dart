// 메모리 Repository — 서버 없이 도는 데모 모드(--dart-define=DEMO=true)용.
// 수업 과제의 "json-server에서 읽고 쓰기"는 HttpNoticeRepository로 한다. 이 파일은 데모 전용이다.
// 공지는 인터넷에서 받은 최신 자료(feed.json) → 휴대폰에 저장해 둔 자료 → 앱에 들어 있는 demo_data.dart 순으로 쓴다.
// 아이폰에서는 내 조건 · 지원 예정 · 알림 설정과 받은 공지 · 본 번호를 휴대폰에 저장한다. 웹과 테스트에서는 메모리에만 둔다.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../logic/feed.dart';
import '../models/alert_settings.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/major.dart';
import '../models/notice.dart';
import '../models/notice_feed.dart';
import '../models/plan.dart';
import '../models/profile.dart';
import 'demo_data.dart';
import 'device_bridge.dart';
import 'notice_repository.dart';

export 'demo_data.dart';

class MemoryNoticeRepository implements NoticeRepository {
  /// [device]가 없으면 메모리에만 두고, [client]가 없으면 인터넷에서 받지 않는다
  MemoryNoticeRepository({this._device, this._client});

  final DeviceBridge? _device;
  final http.Client? _client;

  // 진짜 서버처럼 조금 기다린다 → 로딩 상태가 잠깐 보인다
  static const _latency = Duration(milliseconds: 400);

  // ── 공지 ──
  NoticeFeed? _feed; // 받았거나 휴대폰에서 되살린 자료. 없으면 앱에 들어 있는 것을 쓴다

  /// 복사본을 준다 (화면이 원본을 직접 못 바꾸게)
  Future<List<T>> _copy<T>(List<T> Function() items) async {
    await _restore();
    final copy = List.of(items());
    // 최신 공지를 받을 때는 진짜로 기다리므로 흉내 내지 않는다
    return _client == null ? Future.delayed(_latency, () => copy) : copy;
  }

  @override
  Future<List<Notice>> fetchNotices() =>
      _copy(() => _feed?.notices ?? demoNotices);

  @override
  Future<List<Detail>> fetchDetails() =>
      _copy(() => _feed?.details ?? demoDetails);

  @override
  Future<List<Condition>> fetchConditions() =>
      _copy(() => _feed?.conditions ?? demoConditions);

  @override
  Future<List<Major>> fetchMajors() => _copy(() => _feed?.majors ?? demoMajors);

  @override
  FeedCheck? get feedCheck => _client == null ? null : _check;
  FeedCheck _check = (state: FeedState.checking, at: null);

  Future<void>? _refreshing;

  @override
  Future<void> refresh() =>
      _refreshing ??= _download().whenComplete(() => _refreshing = null);

  Future<void> _download() async {
    await _restore();
    final client = _client;
    if (client == null) return;
    try {
      final res = await client
          .get(feedUri(DateTime.now()))
          .timeout(const Duration(seconds: 15));
      final feed = res.statusCode == 200
          ? NoticeFeed.fromJson(jsonDecode(utf8.decode(res.bodyBytes)))
          : null;
      if (feed == null) throw const FormatException('쓸 수 없는 공지 자료');
      final now = _feed;
      // 가진 것보다 예전 자료가 오면 바꾸지 않는다 (배포 직후에는 섞여 올 수 있다)
      if (now == null || feed.madeAt.isAfter(now.madeAt)) {
        _feed = feed;
        await _save();
      }
      _check = (state: FeedState.latest, at: DateTime.now());
    } on http.ClientException {
      _check = (state: FeedState.offline, at: null); // 연결하지 못했다
    } catch (e) {
      debugPrint('최신 공지를 받지 못함: $e');
      _check = (state: FeedState.failed, at: null);
    }
  }

  Set<int>? _seen; // 지난번까지 본 공지 번호

  @override
  Future<Set<int>?> fetchSeen() async {
    await _restore();
    return _seen;
  }

  @override
  Future<void> saveSeen(Set<int> ids) async {
    await _restore();
    if (setEquals(ids, _seen)) return;
    _seen = Set.of(ids);
    await _save();
  }

  // ── 내 조건 · 알림 설정 · 지원 예정 (아이폰에서는 앱을 껐다 켜도 남는다) ──
  Profile _profile = demoProfile;
  AlertSettings _settings = const AlertSettings();
  final _plans = <Plan>[];
  int _nextPlanId = 1;
  bool _mineSaved = false; // 셋을 바꾼 적이 있나. 처음 값이면 저장하지 않는다

  @override
  bool get savesOnPhone => _device?.isIphone ?? false;

  Future<void>? _restoring;

  /// 처음 읽을 때 한 번, 휴대폰에 저장해 둔 것을 되살린다
  Future<void> _restore() => _restoring ??= _load();

  Future<void> _load() async {
    final text = await _device?.loadState();
    if (text == null) return;
    Object? saved;
    try {
      saved = jsonDecode(text);
    } on FormatException {
      saved = null;
    }
    if (saved is Map) {
      _restoreMine(saved);
      _feed = NoticeFeed.fromJson(saved['feed']);
      final seen = saved['seen'];
      if (seen is List && seen.every((id) => id is int)) {
        _seen = {...seen.cast<int>()};
      }
    }
    // 읽을 수 없는 것만 버리고 나머지는 남긴다 (공지 자료가 깨져도 내 조건은 그대로)
    if (_encode() != text) await _save();
  }

  void _restoreMine(Map<Object?, Object?> saved) {
    try {
      final settings = saved['settings'] as Map;
      final profile = Profile.fromJson(saved['profile']);
      final ids = [...(saved['plans'] as List).cast<int>()];
      // 셋을 모두 읽은 다음에 바꾼다. 하나만 되살아나 섞이지 않게
      _profile = profile;
      _settings = AlertSettings.fromJson(settings);
      _plans.addAll([for (final id in ids) _newPlan(id)]);
      _mineSaved = true;
    } catch (_) {
      // 저장한 적이 없거나 읽을 수 없으면 처음 값을 쓴다
    }
  }

  /// 휴대폰에 저장할 글자. 저장할 것이 없으면 null
  String? _encode() {
    final state = {
      if (_mineSaved) ...{
        'profile': _profile.toJson(),
        'settings': _settings.toJson(),
        'plans': [for (final p in _plans) p.noticeId],
      },
      'feed': ?_feed?.json,
      'seen': ?_seen?.toList(),
    };
    return state.isEmpty ? null : jsonEncode(state);
  }

  Future<void> _save() async {
    if (savesOnPhone) await _device?.saveState(_encode());
  }

  Plan _newPlan(int noticeId) => Plan(id: _nextPlanId++, noticeId: noticeId);

  Future<T> _read<T>(T Function() value) async {
    await _restore();
    return Future.delayed(_latency, value);
  }

  /// 바꾸고, 바뀐 셋을 휴대폰에 저장한다
  Future<T> _change<T>(T Function() change) async {
    final result = await _read(change);
    _mineSaved = true;
    await _save();
    return result;
  }

  @override
  Future<Profile> fetchProfile() => _read(() => _profile);

  @override
  Future<Profile> saveProfile(Profile profile) =>
      _change(() => _profile = profile);

  @override
  Future<AlertSettings> fetchSettings() => _read(() => _settings);

  @override
  Future<AlertSettings> saveSettings(AlertSettings settings) =>
      _change(() => _settings = settings);

  @override
  Future<List<Plan>> fetchPlans() => _read(() => List.of(_plans));

  @override
  Future<Plan> addPlan(int noticeId) => _change(() {
    final plan = _newPlan(noticeId);
    _plans.add(plan);
    return plan;
  });

  @override
  Future<void> removePlan(int id) =>
      _change(() => _plans.removeWhere((p) => p.id == id));

  /// 내 조건 · 지원 예정 · 알림 설정만 지운다. 받아 둔 공지와 본 번호는 남긴다
  @override
  Future<void> resetMine() async {
    await _read(() {
      _profile = demoProfile;
      _settings = const AlertSettings();
      _plans.clear();
      _mineSaved = false;
    });
    await _save();
  }
}
