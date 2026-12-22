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

  /// 전공을 읽지 못하면 오류로 처리한다. ""로 두면 "배정 전"이 되어 판정이 틀리기 때문이다.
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
