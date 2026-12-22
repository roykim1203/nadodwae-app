// Detail · Condition · Profile · Major의 fromJson 테스트
// 형식이 틀린 값 때문에 앱이 멈추거나, 조건이 사라져 판정이 틀리지 않는지 확인한다.
import 'package:final_starter/models/condition.dart';
import 'package:final_starter/models/detail.dart';
import 'package:final_starter/models/major.dart';
import 'package:final_starter/models/profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Detail: 형식이 틀린 칸은 비워 두고, 번호가 없으면 뺀다', () {
    final d = Detail.fromJson({
      'id': 7,
      'openToAll': 'yes', // true가 아니면 누구나로 보지 않는다
      'start': '2026-12-28',
      'end': '1/4까지',
      'how': null,
    })!;
    expect((d.id, d.openToAll, d.start, d.end), (7, false, '2026-12-28', ''));
    expect([d.how, d.note, d.evidence, d.evidenceHl], everyElement(''));
    expect(Detail.fromJson({'how': '번호 없음'}), isNull);
  });

  test('Condition: 칸 이름이 없으면 unknown으로 남긴다 (조건이 사라지지 않게)', () {
    final c = Condition.fromJson({
      'id': 1,
      'noticeId': 7,
      'min': 2.8,
      'max': '4.3',
      'label': '평점',
    })!;
    expect((c.noticeId, c.field, c.min, c.max), (7, 'unknown', 2.8, null));
    expect(Condition.fromJson({'id': 1, 'field': 'gpa'}), isNull);
  });

  test('Profile: null과 형식이 틀린 칸은 비운 칸으로 읽는다', () {
    final p = Profile.fromJson({
      'major': '',
      'semesters': 4,
      'gpa': 3.2,
      'credits': null,
      'toefl': '90점',
    });
    expect((p.major, p.semesters, p.gpa), ('', 4, 3.2));
    expect([p.credits, p.toefl, p.korean], everyElement(isNull));
  });

  test('Profile: 전공을 읽지 못하면 배정 전으로 넘기지 않고 오류를 낸다', () {
    expect(() => Profile.fromJson({'gpa': 3.2}), throwsFormatException);
    expect(() => Profile.fromJson([]), throwsFormatException);
  });

  test('Profile 요약: 비운 칸이 있으면 몇 개인지 알려 준다', () {
    const full = Profile(
      major: '국제통상',
      semesters: 4,
      gpa: 3.2,
      credits: 18,
      toefl: 90,
      korean: true,
    );
    expect(full.summary, '4학기 이수 · 평점 3.2 · TOEFL 90');
    const part = Profile(major: '', semesters: 4, gpa: 3, korean: false);
    expect(part.summary, '4학기 이수 · 평점 3.0 · 비운 칸 2개');
    const none = Profile(major: '국제통상');
    expect(none.summary, '아직 적은 조건이 없어요 · 비운 칸 5개');
  });

  test('Major: 이름이 없으면 뺀다', () {
    expect(Major.fromJson({'id': 1, 'name': '국제통상'})!.name, '국제통상');
    expect(Major.fromJson({'id': 1}), isNull);
  });
}
