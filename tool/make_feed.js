// server/db.seed.json → feed.json (데모 모드의 앱이 켤 때마다 읽는 최신 공지 자료)
// 내 조건 · 지원 예정 · 알림 설정은 개인 조건이라 넣지 않는다. 넣을 네 가지만 이름으로 고른다.
//   node tool/make_feed.js [저장할 곳]   (처음 값 build/web/feed.json, 배포할 때 pages.yml이 부른다)
const fs = require('fs');
const path = require('path');

const KEYS = ['notices', 'details', 'conditions', 'majors'];

/// 시드에서 공지 자료만 뽑고 만든 시각을 더한다. 비었거나 빠진 것이 있으면 만들지 않는다
function makeFeed(seed, madeAt) {
  const feed = { madeAt: madeAt.toISOString() };
  for (const key of KEYS) {
    if (!Array.isArray(seed[key]) || seed[key].length === 0) throw new Error(`시드에 ${key}가 없습니다.`);
    feed[key] = seed[key];
  }
  return feed;
}

if (require.main === module) {
  const root = path.join(__dirname, '..');
  const out = path.resolve(process.argv[2] ?? path.join(root, 'build', 'web', 'feed.json'));
  const seed = JSON.parse(fs.readFileSync(path.join(root, 'server', 'db.seed.json'), 'utf8'));
  const feed = makeFeed(seed, new Date());
  fs.writeFileSync(out, JSON.stringify(feed));
  console.log(`만들었습니다: 공지 ${feed.notices.length} · 정리 ${feed.details.length} · 조건 ${feed.conditions.length} → ${out}`);
}

module.exports = { makeFeed };
