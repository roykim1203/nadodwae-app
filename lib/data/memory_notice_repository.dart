// 메모리 Repository — 서버 없이 도는 데모 모드(--dart-define=DEMO=true)용.
// 수업 과제의 "json-server에서 읽고 쓰기"는 HttpNoticeRepository로 한다. 이 파일은 데모 전용이다.
// 데이터는 시드와 같은 demo_data.dart에 있다.
// 아이폰에서는 내 조건 · 지원 예정 · 알림 설정만 휴대폰에 저장한다. 웹과 테스트에서는 메모리에만 둔다.
import 'dart:convert';

import '../models/alert_settings.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/major.dart';
import '../models/notice.dart';
import '../models/plan.dart';
import '../models/profile.dart';
import 'demo_data.dart';
import 'device_bridge.dart';
import 'notice_repository.dart';

export 'demo_data.dart';

class MemoryNoticeRepository implements NoticeRepository {
  /// [device]가 없으면 메모리에만 둔다
  MemoryNoticeRepository({this._device});

  final DeviceBridge? _device;

  // 진짜 서버처럼 조금 기다린다 → 로딩 상태가 잠깐 보인다
  static const _latency = Duration(milliseconds: 400);

  /// 복사본을 준다 (화면이 원본을 직접 못 바꾸게)
  Future<List<T>> _copy<T>(List<T> items) =>
      Future.delayed(_latency, () => List.of(items));

  @override
  Future<List<Notice>> fetchNotices() => _copy(demoNotices);

  @override
  Future<List<Detail>> fetchDetails() => _copy(demoDetails);

  @override
  Future<List<Condition>> fetchConditions() => _copy(demoConditions);

  @override
  Future<List<Major>> fetchMajors() => _copy(demoMajors);

  // ── 내 조건 · 알림 설정 · 지원 예정 (아이폰에서는 앱을 껐다 켜도 남는다) ──
  Profile _profile = demoProfile;
  AlertSettings _settings = const AlertSettings();
  final _plans = <Plan>[];
  int _nextPlanId = 1;

  @override
  bool get savesOnPhone => _device?.isIphone ?? false;

  Future<void>? _restoring;

  /// 처음 읽을 때 한 번, 휴대폰에 저장해 둔 셋을 되살린다
  Future<void> _restore() => _restoring ??= _load();

  Future<void> _load() async {
    final text = await _device?.loadState();
    if (text == null) return;
    try {
      final saved = jsonDecode(text);
      final plans = saved is Map ? saved['plans'] : null;
      final settings = saved is Map ? saved['settings'] : null;
      if (plans is! List || settings is! Map) throw const FormatException();
      final profile = Profile.fromJson((saved as Map)['profile']);
      final ids = plans.cast<int>().toList();
      // 셋을 모두 읽은 다음에 바꾼다. 하나만 되살아나 섞이지 않게
      _profile = profile;
      _settings = AlertSettings.fromJson(settings);
      _plans.addAll([for (final id in ids) _newPlan(id)]);
    } catch (_) {
      await _device?.saveState(null); // 읽을 수 없는 값은 버리고 처음 값을 쓴다
    }
  }

  Plan _newPlan(int noticeId) => Plan(id: _nextPlanId++, noticeId: noticeId);

  Future<T> _read<T>(T Function() value) async {
    await _restore();
    return Future.delayed(_latency, value);
  }

  /// 바꾸고, 바뀐 셋을 휴대폰에 저장한다. 공지 데이터는 앱에 들어 있어서 저장하지 않는다
  Future<T> _change<T>(T Function() change) async {
    final result = await _read(change);
    await _device?.saveState(
      jsonEncode({
        'profile': _profile.toJson(),
        'settings': _settings.toJson(),
        'plans': [for (final p in _plans) p.noticeId],
      }),
    );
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

  @override
  Future<void> resetMine() async {
    await _read(() {
      _profile = demoProfile;
      _settings = const AlertSettings();
      _plans.clear();
    });
    await _device?.saveState(null);
  }
}
