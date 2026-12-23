// server/db.seed.json → lib/data/demo_data.dart (서버 없는 데모 모드의 데이터)
// 시드와 데모를 손으로 따로 고치면 어긋나므로, 시드를 고친 뒤 이 파일로 데모를 다시 만든다.
//   node tool/make_demo_data.js           다시 만들기 (그다음 dart format lib/data/demo_data.dart)
//   node tool/make_demo_data.js --check   시드와 같은지만 보기 (다르면 종료 코드 1)
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const out = path.join(root, 'lib', 'data', 'demo_data.dart');
const seed = JSON.parse(fs.readFileSync(path.join(root, 'server', 'db.seed.json'), 'utf8'));

/// 값 → Dart 글자. 글자는 작은따옴표로 감싸고 \ ' $를 막는다
const dart = (v) =>
  Array.isArray(v)
    ? `[${v.map((x) => (typeof x === 'string' ? dart(x) : record(x))).join(', ')}]`
    : typeof v === 'string'
    ? `'${v.replace(/[\\'$]/g, (c) => `\\${c}`).replace(/\n/g, '\\n')}'`
    : String(v);

/// { date, label } → (date: '…', label: '…')
const record = (o) => `(${Object.entries(o).map(([key, v]) => `${key}: ${dart(v)}`).join(', ')})`;

/// 빈 값(null · "" · false · 빈 목록)과 kind의 apply는 모델의 기본값과 같아서 쓰지 않는다. value는 false도 뜻이 있다
const object = (type, item) => {
  const skip = (key, v) =>
    v === null || v === '' || v.length === 0 || (v === false && key !== 'value') || (key === 'kind' && v === 'apply');
  const args = Object.entries(item).filter(([key, v]) => !skip(key, v));
  return `${type}(${args.map(([key, v]) => `${key}: ${key === 'kind' ? `NoticeKind.${v}` : dart(v)}`).join(', ')})`;
};

const list = (name, type, items) =>
  `const ${name} = [\n${items.map((i) => `  ${object(type, i)},`).join('\n')}\n];`;

const text = `// 데모 모드(서버 없음)의 데이터 — server/db.seed.json과 같은 값이다.
// 이 파일은 고치지 않는다. 시드를 고친 뒤 node tool/make_demo_data.js로 다시 만든다.
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/major.dart';
import '../models/notice.dart';
import '../models/profile.dart';

/// 공지 ${seed.notices.length}건
${list('demoNotices', 'Notice', seed.notices)}

/// 공지 원문을 채팅 AI가 읽고 정리한 값 ${seed.details.length}건
${list('demoDetails', 'Detail', seed.details)}

/// 지원 조건 ${seed.conditions.length}줄
${list('demoConditions', 'Condition', seed.conditions)}

/// 전공 ${seed.majors.length}개
${list('demoMajors', 'Major', seed.majors)}

/// 내 조건 예시 — 지어낸 값
const demoProfile = ${object('Profile', seed.profile)};
`;

// 줄바꿈과 마지막 쉼표는 dart format이 바꾸므로 빼고 비교한다
const bare = (s) => s.replace(/\s+/g, '').replace(/,(?=[)\]])/g, '');
if (process.argv.includes('--check')) {
  const same = fs.existsSync(out) && bare(fs.readFileSync(out, 'utf8')) === bare(text);
  console.log(same ? '데모 데이터가 시드와 같습니다.' : '데모 데이터가 시드와 다릅니다. node tool/make_demo_data.js로 다시 만드세요.');
  process.exitCode = same ? 0 : 1;
} else {
  fs.writeFileSync(out, text);
  console.log(`만들었습니다: 공지 ${seed.notices.length} · 정리 ${seed.details.length} · 조건 ${seed.conditions.length}`);
}
