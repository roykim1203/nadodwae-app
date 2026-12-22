// Repository — 서버와 이야기하는 곳은 여기뿐이다. 화면은 이 파일을 모른다.
// 테스트에서는 FakeNoticeRepository(test/fakes.dart)로 바꿔 끼운다. → 서버 없이 테스트
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/major.dart';
import '../models/notice.dart';
import '../models/profile.dart';

/// 화면·ViewModel이 기대하는 약속(인터페이스). 구현은 바꿔 끼울 수 있다.
abstract class NoticeRepository {
  Future<List<Notice>> fetchNotices();
  Future<List<Detail>> fetchDetails();
  Future<List<Condition>> fetchConditions();
  Future<List<Major>> fetchMajors();
  Future<Profile> fetchProfile();
}

/// json-server를 쓰는 실제 구현
class HttpNoticeRepository implements NoticeRepository {
  final _client = http.Client();
  static const _timeout = Duration(seconds: 5);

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

  /// GET /path — await로 응답을 기다린 뒤 JSON으로 푼다
  Future<Object?> _get(String path) async {
    final res = await _client.get(_uri(path)).timeout(_timeout);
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
