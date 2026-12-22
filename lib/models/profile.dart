// 데이터 모양 — server/db.json의 "profile"(내 조건). 전공만 필수이고 나머지는 비워도 된다.
// 실명 · 학번은 받지 않는다.
import 'json_read.dart';

class Profile {
  const Profile({
    required this.major,
    this.semesters,
    this.gpa,
    this.credits,
    this.toefl,
    this.korean,
  });

  final String major; // 전공 이름. ""면 전공 배정 전
  final int? semesters; // 이수한 학기 수
  final num? gpa; // 전 학년 평점 (4.3 만점)
  final int? credits; // 직전 학기에 이수한 학점
  final int? toefl; // TOEFL iBT 점수
  final bool? korean; // 대한민국 국적이면 true, 외국 국적이면 false
  // 위 다섯 칸의 null = 비워 둔 칸. 판정에서 "확인 필요"가 된다

  /// 비워 둔 칸 수 (전공은 필수라 세지 않는다)
  int get blankCount =>
      [semesters, gpa, credits, toefl, korean].where((v) => v == null).length;

  /// 목록 위 "내 조건" 카드의 한 줄 (예: 4학기 이수 · 평점 3.2 · TOEFL 90)
  String get summary {
    final filled = [
      if (semesters != null) '$semesters학기 이수',
      if (gpa case final gpa?) '평점 ${gpaText(gpa)}',
      if (toefl != null) 'TOEFL $toefl',
    ];
    return [
      if (filled.isEmpty) '아직 적은 조건이 없어요' else ...filled,
      if (blankCount > 0) '비운 칸 $blankCount개',
    ].join(' · ');
  }

  /// 전공을 읽지 못하면 오류로 처리한다. ""로 두면 "배정 전"이 되어 판정이 틀리기 때문이다.
  /// 서버로 보낼 모양. 비운 칸도 null로 보내야 서버에 남은 옛 값이 지워진다
  Map<String, Object?> toJson() => {
    'major': major,
    'semesters': semesters,
    'gpa': gpa,
    'credits': credits,
    'toefl': toefl,
    'korean': korean,
  };

  static Profile fromJson(Object? json) {
    if (json is! Map || json['major'] is! String) {
      throw const FormatException('내 조건에 전공이 없습니다');
    }
    final korean = json['korean'];
    return Profile(
      major: readText(json, 'major'),
      semesters: readNumber(json, 'semesters')?.toInt(),
      gpa: readNumber(json, 'gpa'),
      credits: readNumber(json, 'credits')?.toInt(),
      toefl: readNumber(json, 'toefl')?.toInt(),
      korean: korean is bool ? korean : null,
    );
  }
}

/// 평점은 3.0처럼 소수 첫째 자리까지는 늘 보여 준다 (3 → 3.0, 3.25 → 3.25)
String gpaText(num gpa) {
  final text = gpa.toStringAsFixed(2);
  return text.endsWith('0') ? text.substring(0, text.length - 1) : text;
}
