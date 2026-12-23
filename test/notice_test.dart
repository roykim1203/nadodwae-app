// Notice.fromJson 테스트 — 서버 데이터가 비었거나 형식이 틀려도 앱이 멈추지 않는지 확인한다.
import 'package:final_starter/models/notice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('모든 칸이 있으면 그대로 읽는다', () {
    final n = Notice.fromJson({
      'id': 2252,
      'title': '바이오생활전공실험2',
      'category': '학사',
      'date': '2026-12-02',
      'link': 'https://example.com/2252',
      'majors': '바이오생활공학',
      'source': '연세대',
      'start': '2026-12-22',
      'end': '2027-01-07',
      'eventEnd': '2027-01-20',
    })!;
    expect((n.id, n.title, n.category), (2252, '바이오생활전공실험2', '학사'));
    expect(n.date, '2026-12-02');
    expect(n.link, 'https://example.com/2252');
    expect(n.majors, '바이오생활공학');
    expect(n.source, '연세대');
    expect(n.period, (start: '2026-12-22', end: '2027-01-07'));
    expect(n.eventEnd, '2027-01-20');
  });

  test('글자 칸이 없거나 형식이 틀리면 빈 글자로 둔다', () {
    final n = Notice.fromJson({
      'id': '7', // 문자로 온 번호도 받는다
      'title': 123,
      'category': null,
      'date': '2026.12.02',
    })!;
    expect(n.id, 7);
    expect([n.title, n.category, n.date, n.link, n.majors], everyElement(''));
  });

  test('출처가 없는 예전 공지는 GLC로 읽고, 날짜가 없으면 비워 둔다', () {
    final n = Notice.fromJson({'id': 1, 'end': '1/4까지'})!;
    expect(n.source, 'GLC');
    expect([n.start, n.end, n.eventEnd], everyElement(''));
  });

  test('종류 · 핵심 내용 · 날짜: 없으면 신청 공지와 빈 목록, 형식이 틀린 줄은 뺀다', () {
    final empty = Notice.fromJson({'id': 1})!;
    expect(empty.kind, NoticeKind.apply);
    expect([...empty.summary, ...empty.dates], isEmpty);

    final n = Notice.fromJson({
      'id': 2,
      'kind': 'info',
      'summary': ['첫째 줄', 3, ''],
      'dates': [
        {'date': '2026-12-29', 'label': '성적 확인'},
        {'date': '12/29', 'label': '날짜 형식이 틀림'},
        '글자',
      ],
    })!;
    expect(n.kind, NoticeKind.info);
    expect(n.summary, ['첫째 줄']);
    expect(n.dates, [(date: '2026-12-29', label: '성적 확인')]);
    // 모르는 종류는 신청 공지로, 목록이 아니면 빈 목록으로
    final odd = Notice.fromJson({'id': 3, 'kind': '행사', 'summary': '글자'})!;
    expect((odd.kind, odd.summary.length), (NoticeKind.apply, 0));
  });

  test('번호가 없거나 Map이 아니면 목록에서 뺀다(null)', () {
    expect(Notice.fromJson({'title': '번호 없음'}), isNull);
    expect(Notice.fromJson('글자'), isNull);
    expect(Notice.fromJson(null), isNull);
  });
}
