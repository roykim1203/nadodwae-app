// 공지 수집 — 사람이 브라우저로 저장한 GLC 공지 목록 페이지를 읽어, 새 공지만 json-server에 넣는다.
//
// 학교 사이트에는 접속하지 않는다(사이트가 프로그램 접속을 403으로 막는다). 저장한 파일만 읽는다.
// /notices에 없는 번호만 POST한다. 이미 있는 공지 · /details · /conditions는 고치지 않는다.
//
// 쓰는 법 (server 폴더에서, 다른 터미널에 npm run mock을 켜 둔 채)
//   npm run collect                                          새 공지 넣기
//   npm run collect -- --dry-run                             서버에 넣지 않고 표로만 보기
//   npm run collect -- --dry-run fixtures/list-sample.html   다른 파일로 보기
const fs = require('fs');
const path = require('path');

const COLLECT_DAYS = 30; // 최근 며칠 안의 공지만 넣을지
const API = process.env.API_BASE || 'http://127.0.0.1:3000';
const INBOX = path.join(__dirname, 'inbox', 'glc-list.html');

/// 제목에 이 말이 있으면 그 전공 공지로 본다
const MAJOR_WORDS = [
  ['국제통상', '국제통상'],
  ['한국언어문화', '한국언어문화교육'],
  ['문화미디어', '문화미디어'],
  ['바이오생활', '바이오생활공학'],
  ['응용정보', '응용정보공학'],
];

/// 사용자에게 안내하고 끝낼 오류 (긴 오류 기록 없이 문장만 보여 준다)
class Guide extends Error {}

/// HTML 조각 → 보이는 글자만. 태그를 빼고, &amp; 같은 표기를 되돌리고, 공백을 정리한다
function toText(html) {
  const named = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ' };
  return html
    .replace(/<[^>]*>/g, '')
    .replace(/&(?:#(\d+)|#x([\da-f]+)|(\w+));/gi, (all, dec, hex, name) => {
      if (dec) return String.fromCodePoint(Number(dec));
      if (hex) return String.fromCodePoint(parseInt(hex, 16));
      return named[name.toLowerCase()] ?? all;
    })
    .replace(/\s+/g, ' ')
    .trim();
}

/// 한 줄(<tr>)에서 class 이름으로 칸(<td>)을 찾는다
function cell(row, className) {
  const m = row.match(new RegExp(`<td class="${className}"[^>]*>([\\s\\S]*?)</td>`));
  return m ? m[1] : '';
}

/// 2026.12.18 → 2026-12-18. 당일 글은 시각(14:30)만 나올 수 있어 저장한 날짜를 쓴다
function toDate(text, savedDate) {
  const m = text.match(/^(\d{4})\.(\d{2})\.(\d{2})$/);
  if (m) return `${m[1]}-${m[2]}-${m[3]}`;
  return /^\d{1,2}:\d{2}$/.test(text) ? savedDate : '';
}

/// 이 컴퓨터 시간 기준 YYYY-MM-DD
function ymd(d) {
  const two = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())}`;
}

/// 목록 페이지 HTML → 공지 목록. 고정 공지와 일반 공지는 칸 구조가 같아 똑같이 읽는다
function parseList(html, savedDate) {
  const notices = new Map(); // 같은 번호가 두 번 나오면 한 번만
  for (const row of html.match(/<tr\b[\s\S]*?<\/tr>/gi) ?? []) {
    const titleCell = cell(row, 'kboard-list-title');
    // 공지 번호는 제목 링크의 uid=. 첫 칸은 화면 번호나 "공지"라서 쓰지 않는다
    const uid = titleCell.match(/href="[^"]*[?&;]uid=(\d+)/);
    if (!uid) continue; // 표의 머리글 줄
    const id = Number(uid[1]);
    const title = toText(
      (titleCell.match(/<div class="kboard-default-cut-strings">([\s\S]*?)<\/div>/)?.[1] ?? '')
        .replace(/<span class="kboard-comments-count">[\s\S]*?<\/span>/g, ''), // 댓글 수는 뺀다
    );
    const category = toText(cell(row, 'kboard-list-category1')) || '기타';
    notices.set(id, {
      id,
      title,
      category,
      date: toDate(toText(cell(row, 'kboard-list-date')), savedDate),
      link: `https://glc.yonsei.ac.kr/?kboard_content_redirect=${id}`,
      majors: MAJOR_WORDS.find(([word]) => title.includes(word))?.[1] ?? '',
      source: 'GLC', // 저장한 페이지로 모으는 곳은 GLC 게시판뿐이다
      // 목록만 보고 알 수 있는 종류는 교원 채용뿐이다. 나머지는 비워 두고 앱이 신청 공지로 읽는다
      ...(category === '채용' && { kind: 'staff' }),
    });
  }
  return [...notices.values()];
}

/// json-server 부르기. 꺼져 있거나 /notices가 없으면 무엇을 할지 알려 준다
async function call(method, body) {
  let res;
  try {
    res = await fetch(`${API}/notices`, {
      method,
      headers: { 'Content-Type': 'application/json' },
      body: body && JSON.stringify(body),
    });
  } catch {
    throw new Guide(`서버(${API})에 연결하지 못했습니다. 다른 터미널에서 npm run mock을 켜 주세요.`);
  }
  if (res.status === 404) {
    throw new Guide('서버에 /notices가 없습니다. npm run reset으로 데이터를 새로 만든 뒤 다시 해 주세요.');
  }
  if (!res.ok) throw new Guide(`서버가 ${method} /notices에 ${res.status}로 답했습니다.`);
  return res.json();
}

async function main() {
  const args = process.argv.slice(2);
  const dryRun = args.includes('--dry-run');
  const file = args.find((a) => !a.startsWith('--')) ?? INBOX;

  if (!fs.existsSync(file)) {
    // Windows는 확장자를 숨겨서 glc-list.html.html로 저장되기 쉽다
    const doubled = fs.existsSync(`${file}.html`)
      ? `\n${path.basename(file)}.html 파일이 있습니다. 이름을 ${path.basename(file)}로 바꿔 주세요.`
      : '';
    throw new Guide(
      file === INBOX
        ? `브라우저에서 목록 페이지를 Ctrl+S(웹페이지, HTML만)로 server/inbox/glc-list.html에 저장하세요.${doubled}`
        : `파일이 없습니다: ${file}`,
    );
  }

  const all = parseList(fs.readFileSync(file, 'utf8'), ymd(fs.statSync(file).mtime));
  if (all.length === 0) {
    throw new Guide('공지를 한 건도 찾지 못했습니다. 목록 페이지(/notice/?mod=list)를 저장한 파일인지 확인해 주세요.');
  }

  const since = new Date();
  since.setDate(since.getDate() - COLLECT_DAYS);
  const recent = all.filter((n) => n.date >= ymd(since)); // 날짜를 못 읽으면 ""라서 빠진다
  const broken = all.filter((n) => !n.date || !n.title);
  console.log(`읽은 공지 ${all.length}건 → 최근 ${COLLECT_DAYS}일(${ymd(since)}부터) ${recent.length}건`);
  if (broken.length) {
    console.warn(`제목이나 날짜를 읽지 못한 공지: ${broken.map((n) => n.id).join(', ')}`);
  }

  if (dryRun) {
    console.table(recent.map(({ id, category, date, majors, title }) => ({ id, category, date, majors, title })));
    console.log('--dry-run이라 서버에 넣지 않았습니다.');
    return;
  }

  const known = new Set((await call('GET')).map((n) => String(n.id)));
  const fresh = recent.filter((n) => n.title && !known.has(String(n.id)));
  for (const notice of fresh) {
    await call('POST', notice);
    console.log(`+ [${notice.category}] ${notice.title}`);
  }
  console.log(`새로 넣은 공지 ${fresh.length}건 (이미 있던 공지 ${recent.length - fresh.length}건은 그대로)`);
}

main().catch((e) => {
  console.error(e instanceof Guide ? e.message : e);
  process.exitCode = 1;
});
