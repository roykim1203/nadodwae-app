// Repository — 서버와 이야기하는 곳은 여기뿐이다. 화면은 이 파일을 모른다.
// 테스트에서는 FakeNoticeRepository(test/fakes.dart)로 바꿔 끼운다. → 서버 없이 테스트
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../logic/feed.dart';
import '../models/alert_settings.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/major.dart';
import '../models/notice.dart';
import '../models/plan.dart';
import '../models/profile.dart';
import 'demo_data.dart' show demoProfile;

/// 화면·ViewModel이 기대하는 약속(인터페이스). 구현은 바꿔 끼울 수 있다.
abstract class NoticeRepository {
  Future<List<Notice>> fetchNotices();
  Future<List<Detail>> fetchDetails();
  Future<List<Condition>> fetchConditions();
  Future<List<Major>> fetchMajors();
  Future<Profile> fetchProfile();

  /// 내 조건을 저장하고, 저장된 값을 돌려준다
  Future<Profile> saveProfile(Profile profile);

  Future<List<Plan>> fetchPlans();

  /// 지원 예정에 담고, 서버가 번호를 붙인 결과를 돌려준다
  Future<Plan> addPlan(int noticeId);
  Future<void> removePlan(int id);

  Future<AlertSettings> fetchSettings();
  Future<AlertSettings> saveSettings(AlertSettings settings);

  /// 내 조건 · 지원 예정 · 알림 설정을 지우고 처음 값(시드의 예시)으로 돌린다
  Future<void> resetMine();

  /// 내 조건을 이 휴대폰에만 저장하나 (서버로 보내지 않나)
  bool get savesOnPhone;

  // ── 데모 모드의 최신 공지 (json-server는 읽을 때마다 최신이라 할 일이 없다) ──
  /// 최신 공지를 받아 둔다. 받지 못해도 오류를 내지 않고 [feedCheck]에 남긴다
  Future<void> refresh();

  /// 최신 공지를 확인한 결과. json-server를 쓰면 null
  FeedCheck? get feedCheck;

  /// 지난번까지 본 공지 번호. 저장한 것이 없으면 null
  Future<Set<int>?> fetchSeen();
  Future<void> saveSeen(Set<int> ids);
}

/// json-server를 쓰는 실제 구현
class HttpNoticeRepository implements NoticeRepository {
  /// [client]는 테스트에서 서버 흉내를 넣을 때만 준다
  HttpNoticeRepository({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 5);
  static const _json = {'Content-Type': 'application/json; charset=utf-8'};

  Uri _uri(String path) => Uri.parse('$apiBase/$path');

  @override
  Future<List<Notice>> fetchNotices() => _getList('notices', Notice.fromJson);

  @override
  Future<List<Detail>> fetchDetails() => _getList('details', Detail.fromJson);

  @override
  Future<List<Condition>> fetchConditions() =>
      _getList('conditions', Condition.fromJson);

  @override
  Future<List<Major>> fetchMajors() => _getList('majors', Major.fromJson);

  @override
  Future<Profile> fetchProfile() async =>
      Profile.fromJson(await _get('profile'));

  @override
  Future<AlertSettings> fetchSettings() async =>
      AlertSettings.fromJson(await _get('settings'));

  /// PATCH /settings
  @override
  Future<AlertSettings> saveSettings(AlertSettings settings) async =>
      AlertSettings.fromJson(await _patch('settings', settings.toJson()));

  /// PATCH /profile
  @override
  Future<Profile> saveProfile(Profile profile) async =>
      Profile.fromJson(await _patch('profile', profile.toJson()));

  /// 보낸 칸만 바꾸고, 저장된 결과를 돌려받는다
  Future<Object?> _patch(String path, Map<String, Object?> body) async =>
      _decode(
        await _client
            .patch(_uri(path), headers: _json, body: jsonEncode(body))
            .timeout(_timeout),
      );

  @override
  Future<List<Plan>> fetchPlans() => _getList('plans', Plan.fromJson);

  /// POST /plans
  @override
  Future<Plan> addPlan(int noticeId) async {
    final res = await _client
        .post(
          _uri('plans'),
          headers: _json,
          body: jsonEncode({'noticeId': noticeId}),
        )
        .timeout(_timeout);
    return Plan.fromJson(_decode(res)) ??
        (throw const FormatException('담은 결과에 번호가 없습니다'));
  }

  /// DELETE /plans/{id}
  @override
  Future<void> removePlan(int id) async =>
      _check(await _client.delete(_uri('plans/$id')).timeout(_timeout));

  @override
  Future<void> resetMine() async {
    await saveProfile(demoProfile);
    await saveSettings(const AlertSettings());
    for (final plan in await fetchPlans()) {
      await removePlan(plan.id);
    }
  }

  @override
  bool get savesOnPhone => false;

  @override
  Future<void> refresh() async {}

  @override
  FeedCheck? get feedCheck => null;

  @override
  Future<Set<int>?> fetchSeen() async => null;

  @override
  Future<void> saveSeen(Set<int> ids) async {}

  /// GET /path — await로 응답을 기다린다
  Future<Object?> _get(String path) async =>
      _decode(await _client.get(_uri(path)).timeout(_timeout));

  /// 응답 → JSON. 실패한 응답이면 오류를 낸다
  Object? _decode(http.Response res) {
    _check(res);
    // 한글이 깨지지 않도록 bytes를 UTF-8로 직접 디코딩
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  /// 배열을 받아 모델 목록으로. 번호가 없는 항목(null)은 뺀다
  Future<List<T>> _getList<T extends Object>(
    String path,
    T? Function(Object?) fromJson,
  ) async {
    final decoded = await _get(path);
    if (decoded is! List) throw const FormatException('배열이 아닙니다');
    return [for (final item in decoded) ?fromJson(item)];
  }

  void _check(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw http.ClientException('HTTP ${res.statusCode}', res.request?.url);
    }
  }
}
