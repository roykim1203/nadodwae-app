// 메모리 Repository — 서버 없이 도는 데모 모드(--dart-define=DEMO=true)용.
// 수업 과제의 "json-server에서 읽고 쓰기"는 HttpNoticeRepository로 한다. 이 파일은 데모 전용이다.
import '../models/notice.dart';
import 'notice_repository.dart';

class MemoryNoticeRepository implements NoticeRepository {
  // 진짜 서버처럼 조금 기다린다 → 로딩 상태가 잠깐 보인다
  static const _latency = Duration(milliseconds: 400);

  @override
  Future<List<Notice>> fetchNotices() async {
    await Future<void>.delayed(_latency);
    return List.of(demoNotices); // 복사본을 준다 (화면이 원본을 직접 못 바꾸게)
  }
}

/// 데모 모드의 공지 (server/db.seed.json의 notices와 같은 6건)
const demoNotices = [
  Notice(
    id: 2265,
    title: '[27년1월까지] 라엘코리아 인턴채용공고(정규직전환)',
    category: '취업',
    date: '2026-12-18',
    link: 'https://glc.yonsei.ac.kr/?kboard_content_redirect=2265',
  ),
  Notice(
    id: 2264,
    title: '2027학년도 2학기 GLC 교환학생 모집(~1/4(월))',
    category: '일반',
    date: '2026-12-17',
    link: 'https://glc.yonsei.ac.kr/?kboard_content_redirect=2264',
  ),
  Notice(
    id: 2261,
    title: '2027학년도 1학기 AI융합심화전공 신청 안내',
    category: '학사',
    date: '2026-12-15',
    link: 'https://glc.yonsei.ac.kr/?kboard_content_redirect=2261',
  ),
  Notice(
    id: 2258,
    title: '2027학년도 1학기 캠퍼스내 복수전공 신청 안내',
    category: '학사',
    date: '2026-12-15',
    link: 'https://glc.yonsei.ac.kr/?kboard_content_redirect=2258',
  ),
  Notice(
    id: 2253,
    title: '2026학년도 겨울학기 GLC행정팀 근로장학생(자체) 모집 공고',
    category: '장학',
    date: '2026-12-09',
    link: 'https://glc.yonsei.ac.kr/?kboard_content_redirect=2253',
  ),
  Notice(
    id: 2250,
    title: '[한국농어촌희망재단] 2027년 1학기 농림축산식품부 대학장학금 선발안내',
    category: '장학',
    date: '2026-11-27',
    link: 'https://glc.yonsei.ac.kr/?kboard_content_redirect=2250',
  ),
];
