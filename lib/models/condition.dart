// 데이터 모양 — server/db.json의 "conditions" 한 항목. 공지 하나에 조건이 여러 줄 있을 수 있다.
import 'json_read.dart';

class Condition {
  const Condition({
    required this.id,
    required this.noticeId,
    this.field = 'unknown',
    this.min,
    this.max,
    this.value,
    this.label = '',
  });

  final int id;
  final int noticeId;

  /// 내 조건의 어느 칸과 비교하나: semesters · gpa · credits · toefl · korean ·
  /// majorAssigned(false = 전공 배정 전인 학생만) · majorIn · gradNot · glc(false = 글로벌인재대학 학생은 대상이 아님) ·
  /// unknown(앱이 비교할 수 없는 조건)
  final String field;
  final num? min; // 이 값 이상
  final num? max; // 이 값 이하
  /// 비교할 값 (true · false · 전공 이름 · 졸업 시기).
  /// toefl에서는 대신할 수 있는 어학 성적 (예: JLPT N2 이상이면 가능)
  final Object? value;
  final String label; // 화면에 보일 조건 문장

  /// 어느 공지의 조건인지 모르면 null. 칸 이름이 비었으면 unknown으로 둬서
  /// 조건 한 줄이 조용히 사라지지 않고 "확인 필요"로 남게 한다.
  static Condition? fromJson(Object? json) {
    if (json is! Map) return null;
    final noticeId = readId(json, 'noticeId');
    if (noticeId == null) return null;
    final field = readText(json, 'field');
    return Condition(
      id: readId(json, 'id') ?? 0,
      noticeId: noticeId,
      field: field.isEmpty ? 'unknown' : field,
      min: readNumber(json, 'min'),
      max: readNumber(json, 'max'),
      value: json['value'],
      label: readText(json, 'label'),
    );
  }
}
