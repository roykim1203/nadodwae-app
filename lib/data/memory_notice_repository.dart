// 메모리 Repository — 서버 없이 도는 데모 모드(--dart-define=DEMO=true)용.
// 수업 과제의 "json-server에서 읽고 쓰기"는 HttpNoticeRepository로 한다. 이 파일은 데모 전용이다.
import '../models/alert_settings.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/major.dart';
import '../models/notice.dart';
import '../models/plan.dart';
import '../models/profile.dart';
import 'notice_repository.dart';

class MemoryNoticeRepository implements NoticeRepository {
  // 진짜 서버처럼 조금 기다린다 → 로딩 상태가 잠깐 보인다
  static const _latency = Duration(milliseconds: 400);

  /// 복사본을 준다 (화면이 원본을 직접 못 바꾸게)
  Future<List<T>> _copy<T>(List<T> items) =>
      Future.delayed(_latency, () => List.of(items));

  @override
  Future<List<Notice>> fetchNotices() =>
      _copy(const [...demoNotices, demoOnlyNotice]);

  @override
  Future<List<Detail>> fetchDetails() => _copy(demoDetails);

  @override
  Future<List<Condition>> fetchConditions() => _copy(demoConditions);

  @override
  Future<List<Major>> fetchMajors() => _copy(demoMajors);

  Profile _profile = demoProfile; // 저장하면 메모리에서만 바뀐다 (새로고침하면 처음으로)

  @override
  Future<Profile> fetchProfile() => Future.delayed(_latency, () => _profile);

  @override
  Future<Profile> saveProfile(Profile profile) =>
      Future.delayed(_latency, () => _profile = profile);

  AlertSettings _settings = const AlertSettings();

  @override
  Future<AlertSettings> fetchSettings() =>
      Future.delayed(_latency, () => _settings);

  @override
  Future<AlertSettings> saveSettings(AlertSettings settings) =>
      Future.delayed(_latency, () => _settings = settings);

  final _plans = <Plan>[]; // 지원 예정도 메모리에만 둔다
  int _nextPlanId = 1;

  @override
  Future<List<Plan>> fetchPlans() => _copy(_plans);

  @override
  Future<Plan> addPlan(int noticeId) => Future.delayed(_latency, () {
    final plan = Plan(id: _nextPlanId++, noticeId: noticeId);
    _plans.add(plan);
    return plan;
  });

  @override
  Future<void> removePlan(int id) =>
      Future.delayed(_latency, () => _plans.removeWhere((p) => p.id == id));
}

/// 시드에는 없고 데모 모드에만 있는 공지. 시드 6건은 모두 조건을 정리해 둬서,
/// 서버 없는 폰에서도 "조건 미정리"와 AI 조건 후보를 볼 수 있게 1건을 더한다
const demoOnlyNotice = Notice(
  id: 2259,
  title: '2027학년도 1학기 캠퍼스내 융복합전공 신청 안내 (연계전공/융합전공)',
  category: '학사',
  date: '2026-12-15',
  link: 'https://glc.yonsei.ac.kr/?kboard_content_redirect=2259',
);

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

/// 공지 본문을 사람이 정리한 값 (시드의 details)
const demoDetails = [
  Detail(
    id: 2265,
    openToAll: true,
    how: '자기소개서를 담당 교수 이메일로 제출',
    note:
        '지원 자격 없이 우대사항만 있음: 화장품 분야 관심, SNS 운영 마이크로 인플루언서, 영어 소통 가능. 마감은 2027년 1월까지(날짜 미기재)',
  ),
  Detail(
    id: 2264,
    start: '2026-12-28',
    end: '2027-01-04',
    how: '서류를 컬러 PDF 한 파일로 묶어 이메일로 제출',
    note: '연세대 파견 경험자와 편입생은 행정팀에 먼저 확인. 일본어 강의 대학은 JLPT 기준이 따로 있음',
    evidence: '지원 직전학기(2026-2학기)까지의 전 학년 평점이 2.8/4.3 (백분율 84점) 이상인 자',
    evidenceHl: '2.8/4.3',
  ),
  Detail(
    id: 2261,
    start: '2026-12-22',
    end: '2026-12-28',
    how: '포탈 학사정보시스템 → 학적 → 융합심화전공신청',
    note: '복수전공 중이어도 신청 가능',
    evidence: 'AI융합심화전공이 개설된 학과 소속의 2학기 이수, 전공 배정된 학생',
    evidenceHl: 'AI융합심화전공이 개설된 학과 소속',
  ),
  Detail(
    id: 2258,
    start: '2026-12-22',
    end: '2026-12-28',
    how: '포탈 학적 메뉴 → 캠퍼스내 복수전공 신청',
    note: '학사편입생과 졸업·수료 신청자는 신청 불가. 최소 평점 기준은 없고 승인 때 전체 평량평균·지원동기·학업계획을 봄',
    evidence: '16학번 이후 제1전공이 승인된 학생(휴학생 포함)으로, 3학기부터 졸업직전 학기까지 신청 가능',
    evidenceHl: '3학기부터 졸업직전 학기까지',
  ),
  Detail(
    id: 2253,
    start: '2026-12-09',
    end: '2026-12-15',
    how: '온라인 신청서로 지원',
    note: '국가근로와 중복 근무 불가',
    evidence: '직전 학기(2026-1학기) 학업성적이 평량평균 2.5 이상인 학부 재적생',
    evidenceHl: '평량평균 2.5 이상',
  ),
  Detail(
    id: 2250,
    start: '2026-12-01',
    end: '2027-01-05',
    how: '한국농어촌희망재단 홈페이지에서 신청',
    evidence: '직전학기 성적(백분위 점수) 70점, 12학점 이수',
    evidenceHl: '직전학기 성적(백분위 점수) 70점',
  ),
];

/// 지원 조건 (시드의 conditions)
const demoConditions = [
  Condition(
    id: 1,
    noticeId: 2264,
    field: 'semesters',
    min: 2,
    label: 'GLC 소속 · 최소 2개 학기 수료',
  ),
  Condition(
    id: 2,
    noticeId: 2264,
    field: 'gpa',
    min: 2.8,
    label: '전 학년 평점 2.8/4.3 이상',
  ),
  Condition(
    id: 3,
    noticeId: 2264,
    field: 'toefl',
    min: 79,
    label: 'TOEFL iBT 79점 이상 (영어 강의 대학)',
  ),
  Condition(
    id: 4,
    noticeId: 2264,
    field: 'gradNot',
    value: '2028-02',
    label: '2028년 2월 졸업예정자 제외 (이수 학기로 8학기 기준 계산)',
  ),
  Condition(
    id: 5,
    noticeId: 2258,
    field: 'majorAssigned',
    value: true,
    label: '제1전공 승인 (16학번 이후)',
  ),
  Condition(
    id: 6,
    noticeId: 2258,
    field: 'semesters',
    min: 2,
    max: 6,
    label: '3학기부터 졸업 직전 학기까지 (다음 학기 기준)',
  ),
  Condition(id: 7, noticeId: 2261, field: 'semesters', min: 2, label: '2학기 이수'),
  Condition(
    id: 8,
    noticeId: 2261,
    field: 'majorAssigned',
    value: true,
    label: '전공 배정',
  ),
  Condition(
    id: 9,
    noticeId: 2261,
    field: 'majorIn',
    value: '응용정보공학',
    label: 'AI융합심화전공 참여 학과 소속 (GLC는 응용정보공학)',
  ),
  Condition(
    id: 10,
    noticeId: 2250,
    field: 'korean',
    value: true,
    label: '대한민국 국적',
  ),
  Condition(
    id: 11,
    noticeId: 2250,
    field: 'semesters',
    min: 4,
    max: 7,
    label: '3~4학년 (2027년 1학기 기준으로 계산)',
  ),
  Condition(
    id: 12,
    noticeId: 2250,
    field: 'credits',
    min: 12,
    label: '직전 학기 12학점 이수',
  ),
  Condition(
    id: 13,
    noticeId: 2250,
    field: 'unknown',
    label: '직전 학기 성적 백분위 70점 이상',
  ),
  Condition(id: 14, noticeId: 2250, field: 'unknown', label: '만 40세 미만'),
  Condition(
    id: 15,
    noticeId: 2253,
    field: 'unknown',
    label: '직전 학기(2026-1) 평량평균 2.5 이상',
  ),
  Condition(
    id: 16,
    noticeId: 2253,
    field: 'unknown',
    label: '한국어 포함 2개 국어 이상 능통',
  ),
];

/// 전공 5개 (시드의 majors)
const demoMajors = [
  Major(id: 1, name: '국제통상'),
  Major(id: 2, name: '한국언어문화교육'),
  Major(id: 3, name: '문화미디어'),
  Major(id: 4, name: '바이오생활공학'),
  Major(id: 5, name: '응용정보공학'),
];

/// 내 조건 예시 — 지어낸 값 (시드의 profile)
const demoProfile = Profile(
  major: '응용정보공학',
  semesters: 4,
  gpa: 3.2,
  credits: 18,
  toefl: 90,
  korean: true,
);
