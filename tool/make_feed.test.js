// feed.json 테스트 — 누구나 볼 수 있는 파일이라 개인 조건이 들어가지 않는지 확인한다. 실행: node --test tool/make_feed.test.js
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');
const test = require('node:test');
const { makeFeed } = require('./make_feed.js');

const seed = JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'server', 'db.seed.json'), 'utf8'));
const now = new Date('2026-12-23T01:00:00Z');

test('공지 자료 네 가지와 만든 시각만 있고, 개인 조건은 없다', () => {
  const feed = makeFeed({ ...seed, extra: [1] }, now);
  assert.deepEqual(Object.keys(feed), ['madeAt', 'notices', 'details', 'conditions', 'majors']);
  assert.equal(feed.madeAt, '2026-12-23T01:00:00.000Z');
  assert.equal(feed.notices.length, seed.notices.length);
  const text = JSON.stringify(feed);
  for (const key of ['profile', 'plans', 'settings', 'semesters":', 'onlyEligible']) {
    assert.ok(!text.includes(`"${key}`), key);
  }
});

test('시드에 공지가 없으면 빈 자료를 만들지 않고 멈춘다', () => {
  assert.throws(() => makeFeed({ ...seed, notices: [] }, now), /notices/);
  assert.throws(() => makeFeed({}, now));
});
