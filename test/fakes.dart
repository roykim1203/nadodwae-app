// 가짜 Repository — 서버 없이 테스트하기 위해 메모리 목록으로 흉내 낸다.
import 'package:final_starter/data/notice_repository.dart';
import 'package:final_starter/models/notice.dart';

class FakeNoticeRepository implements NoticeRepository {
  FakeNoticeRepository({List<Notice>? seed, this.fail = false})
    : notices = [...?seed];

  final List<Notice> notices;
  final bool fail; // true면 GET이 실패한다 (오류 상태 테스트)

  @override
  Future<List<Notice>> fetchNotices() async {
    if (fail) throw Exception('가짜 서버 오류');
    return List.of(notices);
  }
}

/// 테스트용으로 지어낸 공지
const sampleNotices = [
  Notice(id: 1, title: '견본 장학 공지', category: '장학', date: '2026-12-10'),
  Notice(id: 2, title: '견본 학사 공지', category: '학사', date: '2026-12-15'),
];
