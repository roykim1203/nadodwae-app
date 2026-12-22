// 데이터 모양 — server/db.json의 "details" 한 항목. 공지 원문을 채팅 AI가 읽고 정리한 값이다.
// 이 항목이 없는 공지는 "조건 미정리"로 보여 준다.
import 'json_read.dart';
import 'period.dart';

class Detail {
  const Detail({
    required this.id,
    this.openToAll = false,
    this.start = '',
    this.end = '',
    this.how = '',
    this.note = '',
    this.evidence = '',
    this.evidenceHl = '',
  });

  final int id; // 공지 번호와 같다
  final bool openToAll; // 지원 자격 제한이 없는 공지
  final String start; // 신청 시작 YYYY-MM-DD, 원문에 없으면 ""
  final String end; // 신청 마감 YYYY-MM-DD, 원문에 없으면 ""
  final String how; // 신청 방법
  final String note; // 참고
  final String evidence; // 원문 근거 문장
  final String evidenceHl; // 근거 문장에서 강조할 부분

  Period get period => (start: start, end: end);

  static Detail? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = readId(json, 'id');
    if (id == null) return null;
    return Detail(
      id: id,
      openToAll: json['openToAll'] == true,
      start: readDate(json, 'start'),
      end: readDate(json, 'end'),
      how: readText(json, 'how'),
      note: readText(json, 'note'),
      evidence: readText(json, 'evidence'),
      evidenceHl: readText(json, 'evidenceHl'),
    );
  }
}
