// 데이터 모양 — server/db.json의 "notices" 한 항목.
// 새 공지는 수집 스크립트(server/collect.js)가 저장한 파일에서 읽어 넣는다. 12/23까지의 연세대 · 전공 홈페이지 공지는
// 채팅 AI가 옮겨 둔 값이다.
// 앱은 읽기만 한다. (toJson이 없는 이유)
import 'json_read.dart';
import 'period.dart';

/// 공지의 종류
enum NoticeKind {
  apply, // 신청 · 지원하는 공지
  info, // 학교가 알리는 안내
  staff; // 교원 채용

  /// 없거나 모르는 값이면 apply (새로 수집한 공지에는 종류가 없다)
  static NoticeKind fromName(String name) =>
      values.firstWhere((k) => k.name == name, orElse: () => apply);
}

/// 공지에 적힌 날짜 하나 (예: 2026-12-29 · 성적 확인 · 정정 시작)
typedef NoticeDate = ({String date, String label});

class Notice {
  const Notice({
    required this.id,
    this.title = '',
    this.category = '',
    this.date = '',
    this.link = '',
    this.majors = '',
    this.source = 'GLC',
    this.start = '',
    this.end = '',
    this.eventEnd = '',
    this.kind = NoticeKind.apply,
    this.summary = const [],
    this.dates = const [],
  });

  /// 게시판 공지 번호. /details · /conditions · /plans가 이 번호로 공지를 찾는다
  final int id;
  final String title;
  final String category; // 일반 · 학사 · 장학 · 취업 · 모집 · 채용 · 전공 (못 찾으면 기타)
  final String date; // YYYY-MM-DD
  final String link; // 원문 주소
  final String majors; // 전공 공지면 전공 이름, 전체 공지면 빈 문자열
  final String source; // 올라온 곳: 연세대 · GLC · 전공 이름
  final String start; // 신청 시작 YYYY-MM-DD, 없으면 ""
  final String end; // 신청 마감 YYYY-MM-DD, 없으면 ""
  final String eventEnd; // 행사 끝나는 날 YYYY-MM-DD, 없으면 ""
  final NoticeKind kind;
  final List<String> summary; // 채팅 AI가 원문을 읽고 짧게 줄인 핵심 내용
  final List<NoticeDate> dates; // 마감 말고 알아 둘 날짜 (결과 발표 · 행사)

  Period get period => (start: start, end: end);

  /// 어느 게시판의 공지인지 (상세 화면)
  String get sourceText => switch (source) {
    '연세대' => '연세대 공지사항',
    'GLC' => 'GLC 공지 게시판',
    _ => '$source전공 홈페이지',
  };

  /// 화면에 보일 제목. 제목을 읽지 못한 공지도 빈 카드로 보이지 않게 한다
  String get titleOrPlaceholder => title.isEmpty ? '(제목 없음)' : title;

  /// 교원 채용 공고 (학생용이 아니라서 숨길 수 있다)
  bool get isHiring => kind == NoticeKind.staff || category == '채용';

  /// 화면에 보일 날짜 (2026-12-15 → 2026.12.15)
  String get dateText => date.replaceAll('-', '.');

  /// 서버 JSON(Map) → Notice. 글자 칸은 없거나 형식이 틀리면 ""로 둔다 (앱을 멈추지 않게).
  /// 번호가 없으면 어떤 공지인지 알 수 없으므로 null을 돌려주고 목록에서 뺀다.
  static Notice? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = readId(json, 'id');
    if (id == null) return null;
    final source = readText(json, 'source');
    final dates = json['dates'];
    return Notice(
      id: id,
      title: readText(json, 'title'),
      category: readText(json, 'category'),
      date: readDate(json, 'date'),
      link: readText(json, 'link'),
      majors: readText(json, 'majors'),
      source: source.isEmpty ? 'GLC' : source, // 예전 데이터에는 출처가 없다
      start: readDate(json, 'start'),
      end: readDate(json, 'end'),
      eventEnd: readDate(json, 'eventEnd'),
      kind: NoticeKind.fromName(readText(json, 'kind')),
      summary: readTexts(json, 'summary'),
      dates: [
        if (dates is List)
          for (final d in dates)
            if (d is Map && readDate(d, 'date').isNotEmpty)
              (date: readDate(d, 'date'), label: readText(d, 'label')),
      ],
    );
  }
}
