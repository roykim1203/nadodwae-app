// 가짜 Repository — 서버 없이 테스트하기 위해 메모리 목록으로 흉내 낸다.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/data/notice_repository.dart';
import 'package:final_starter/models/condition.dart';
import 'package:final_starter/models/detail.dart';
import 'package:final_starter/models/major.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/models/profile.dart';

class FakeNoticeRepository implements NoticeRepository {
  FakeNoticeRepository({
    List<Notice>? seed,
    this.details = const [],
    this.conditions = const [],
    this.profile = demoProfile,
    this.fail = false,
    this.failProfile = false,
  }) : notices = [...?seed];

  final List<Notice> notices;
  final List<Detail> details;
  final List<Condition> conditions;
  final Profile profile;
  final bool fail; // true면 GET이 모두 실패한다 (오류 상태 테스트)
  final bool failProfile; // true면 내 조건만 실패한다

  Future<T> _reply<T>(T value) async {
    if (fail) throw Exception('가짜 서버 오류');
    return value;
  }

  @override
  Future<List<Notice>> fetchNotices() => _reply(List.of(notices));

  @override
  Future<List<Detail>> fetchDetails() => _reply(details);

  @override
  Future<List<Condition>> fetchConditions() => _reply(conditions);

  @override
  Future<List<Major>> fetchMajors() => _reply(demoMajors);

  @override
  Future<Profile> fetchProfile() {
    if (failProfile) return Future.error(Exception('가짜 내 조건 오류'));
    return _reply(profile);
  }
}

/// 테스트용으로 지어낸 공지
const sampleNotices = [
  Notice(id: 1, title: '견본 장학 공지', category: '장학', date: '2026-12-10'),
  Notice(id: 2, title: '견본 학사 공지', category: '학사', date: '2026-12-15'),
];
