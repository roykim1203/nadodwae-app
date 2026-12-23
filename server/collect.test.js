// 수집 스크립트 테스트 — 지어낸 견본(fixtures)만 읽는다. 서버도 인터넷도 쓰지 않는다. 실행: npm test
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');
const test = require('node:test');
const { BOARDS, dropOddPeriod, pickFresh } = require('./collect.js');

const board = (file) => BOARDS.find((b) => b.file === file);
const read = (file) => board(file).parse(fs.readFileSync(path.join(__dirname, 'fixtures', file), 'utf8'), '2026-12-23');
const brief = ({ id, title, category, date, majors, source }) => [id, title, category, date, majors, source];

test('GLC: 고정 공지 · 댓글 수 · 빈 분류를 읽는다', () => {
  assert.deepEqual(read('glc-list.html').map(brief), [
    [90001, '[견본] 고정 공지 Q&A 안내', '일반', '2026-12-17', '', 'GLC'],
    [90002, '[견본] 바이오생활전공실험2 수강 안내', '학사', '2026-12-02', '바이오생활공학', 'GLC'],
    [90003, '[견본] 분류가 없는 공지', '기타', '2026-12-01', '', 'GLC'],
  ]);
});

test('연세대: 번호 · 제목 · 작성일 · 기간을 읽고, 캠퍼스 이름은 분류로 쓰지 않는다', () => {
  const all = read('yonsei-list.html');
  assert.deepEqual(all.map(brief), [
    [1990001, '[견본] 겨울 장학생 선발 Q&A', '장학', '2026-12-22', '', '연세대'],
    [1990002, '[견본] 수강 신청 안내', '학사', '2026-12-21', '', '연세대'],
    [1990003, '[견본] 봉사단 모집', '모집', '2026-12-20', '', '연세대'],
    [1990004, '[견본] 고정 공지 Q&A 안내', '일반', '2026-12-17', '', '연세대'],
  ]);
  assert.deepEqual([all[0].start, all[0].end], ['2026-12-23', '2027-01-07']);
  assert.deepEqual([all[2].start, all[2].end], [undefined, '2026-01-10']); // "~ 날짜"는 끝나는 날이다
  assert.equal(all[0].link, 'https://www.yonsei.ac.kr/bbs/sc/58/990001/artclView.do');
});

test('응용정보공학: 저장한 JSON을 읽고, 날짜는 이 컴퓨터 시간으로 바꾼다', () => {
  const [first, second] = read('aie-notices.json');
  const at = new Date('2026-12-15T16:30:00.000Z');
  assert.deepEqual([first.id, first.category, first.majors], [109001, '전공', '응용정보공학']);
  assert.equal(first.date, `2026-12-${at.getDate()}`);
  assert.equal(first.link, 'https://aie.yonsei.ac.kr/announcement/9001');
  assert.equal(second.majors, ''); // 공모전은 다른 전공 학생에게도 막지 않는다
  assert.deepEqual(board('aie-notices.json').parse('<html>저장이 잘못됨</html>'), []);
});

test('전공 홈페이지: "공지" 표시는 제목에서 빼고, 두 번째 칸의 날짜를 읽는다', () => {
  const all = read('major-cm.html');
  assert.deepEqual(all.map(brief), [
    [2990011, '[견본] 졸업 작품 상영회', '전공', '2026-12-02', '', '문화미디어'],
    [2990012, '[견본] 문화미디어 특강', '전공', '2026-12-11', '문화미디어', '문화미디어'],
  ]);
  assert.equal(all[0].link, 'https://glccm.yonsei.ac.kr/cm/community/infoNoticeBoard.do?mode=view&articleNo=990011');
  const ids = ['major-cm.html', 'major-bio.html', 'major-inco.html', 'major-klce.html'].map(
    (f) => board(f).parse(fs.readFileSync(path.join(__dirname, 'fixtures', 'major-cm.html'), 'utf8'))[0].id,
  );
  assert.deepEqual(ids, [2990011, 3990011, 4990011, 5990011]); // 곳마다 번호가 겹치지 않는다
});

test('신청 기간이 말이 안 되면 비우고 알려 준다', () => {
  const [ok, tooLong, before] = read('yonsei-list.html').map(dropOddPeriod);
  assert.equal(ok.odd, undefined);
  assert.equal(ok.notice.end, '2027-01-07');
  for (const checked of [tooLong, before]) {
    assert.ok(checked.odd);
    assert.ok(!('start' in checked.notice) && !('end' in checked.notice));
  }
});

test('이미 있는 번호와, 다른 곳에 있는 같은 제목은 넣지 않는다', () => {
  const all = [...read('glc-list.html'), ...read('yonsei-list.html')];
  const { fresh, same } = pickFresh(all, [{ id: 90002, title: '예전 제목', source: 'GLC' }]);
  assert.deepEqual(fresh.map((n) => n.id), [90001, 90003, 1990001, 1990002, 1990003]);
  assert.deepEqual(same.map((s) => [s.notice.id, s.elsewhere]), [[1990004, 'GLC']]);
});
