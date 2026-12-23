// 공지 수집 — 사람이 브라우저로 저장한 공지 목록 파일을 읽어, 새 공지만 json-server에 넣는다.
//
// 학교 사이트에는 접속하지 않는다(사이트가 프로그램 접속을 403으로 막는다). 저장한 파일만 읽는다.
// inbox 폴더에 있는 파일만 읽고, 없는 파일은 건너뛴다. 어느 주소를 어떤 이름으로 저장하는지는 아래 BOARDS에 있다.
// /notices에 없는 번호만 POST한다. 이미 있는 공지 · /details · /conditions는 고치지 않는다.
//
// 쓰는 법 (server 폴더에서, 다른 터미널에 npm run mock을 켜 둔 채)
//   npm run collect                          새 공지 넣기
//   npm run collect -- --dry-run             서버에 넣지 않고 표로만 보기
//   npm run collect -- --dry-run fixtures    다른 폴더의 파일로 보기 (fixtures는 지어낸 견본)
const fs = require('fs');
const path = require('path');

const COLLECT_DAYS = 30; // 최근 며칠 안의 공지만 넣을지
const API = process.env.API_BASE || 'http://127.0.0.1:3000';
const INBOX = path.join(__dirname, 'inbox');

/// 전공 홈페이지 네 곳은 게시판 모양이 같다. 번호가 겹치지 않게 곳마다 큰 수를 더한다
const major = (file, source, url, offset) => ({ file, source, url, parse: (html) => parseMajor(html, { source, url, offset }) });

/// 읽을 수 있는 게시판: 저장할 파일 이름, 올라온 곳, 브라우저로 열 주소
const BOARDS = [
  { file: 'glc-list.html', source: 'GLC', url: 'https://glc.yonsei.ac.kr/notice/?mod=list', parse: parseGlc },
  { file: 'yonsei-list.html', source: '연세대', url: 'https://www.yonsei.ac.kr/sc/254/subview.do', parse: parseYonsei },
  { file: 'aie-notices.json', source: '응용정보공학', url: 'https://aie.yonsei.ac.kr/api/notices/', parse: parseAie },
  major('major-cm.html', '문화미디어', 'https://glccm.yonsei.ac.kr/cm/community/infoNoticeBoard.do', 2000000),
  major('major-bio.html', '바이오생활공학', 'https://bioliving.yonsei.ac.kr/biolife/board/notice.do', 3000000),
  major('major-inco.html', '국제통상', 'https://glcic.yonsei.ac.kr/inco/news/notiBoard.do', 4000000),
  major('major-klce.html', '한국언어문화교육', 'https://glcke.yonsei.ac.kr/klce/notice/notice.do', 5000000),
];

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
    .replace(/<!--[\s\S]*?-->/g, '')
    .replace(/<[^>]*>/g, '')
    .replace(/&(?:#(\d+)|#x([\da-f]+)|(\w+));/gi, (all, dec, hex, name) => {
      if (dec) return String.fromCodePoint(Number(dec));
      if (hex) return String.fromCodePoint(parseInt(hex, 16));
      return named[name.toLowerCase()] ?? all;
    })
    .replace(/\s+/g, ' ')
    .trim();
}

/// class에 [name]이 있는 요소들: { tag: 여는 태그, inner: 안쪽 HTML }. 같은 태그가 겹쳐 있어도 짝을 맞춘다
function byClass(html, name) {
  const found = [];
  for (const open of html.matchAll(/<([a-z][\w-]*)\b[^>]*?\bclass\s*=\s*(["'])([^"']*)\2[^>]*>/gi)) {
    if (!open[3].split(/\s+/).includes(name)) continue;
    const start = open.index + open[0].length;
    const same = new RegExp(`<(/?)${open[1]}\\b[^>]*>`, 'gi');
    same.lastIndex = start;
    let depth = 1;
    let end = html.length;
    for (let m = same.exec(html); m; m = same.exec(html)) {
      depth += m[1] ? -1 : 1;
      if (depth === 0) {
        end = m.index;
        break;
      }
    }
    found.push({ tag: open[0], inner: html.slice(start, end) });
  }
  return found;
}

/// 글자에 나오는 날짜들 (2026.12.18 · 2026-12-18) → 2026-12-18
const datesIn = (text) =>
  [...text.matchAll(/(\d{4})[.-](\d{2})[.-](\d{2})/g)].map((m) => `${m[1]}-${m[2]}-${m[3]}`);

/// 작성일. 당일 글은 시각(14:30)만 나올 수 있어 저장한 날짜를 쓴다
const toDate = (text, savedDate) => datesIn(text)[0] ?? (/^\d{1,2}:\d{2}$/.test(text) ? savedDate : '');

/// 이 컴퓨터 시간 기준 YYYY-MM-DD
function ymd(d) {
  const two = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())}`;
}

/// 공지 하나. 목록만 보고 알 수 있는 종류는 교원 채용뿐이다. 나머지는 비워 두고 앱이 신청 공지로 읽는다
const notice = ({ id, title, category, date, link, source, ...period }) => ({
  id,
  title,
  category: category || '기타',
  date,
  link,
  // 제목에 전공 이름이 없으면 비워 둔다. 전공 홈페이지의 공모전 · 특강을 다른 전공 학생에게 막지 않는다
  majors: MAJOR_WORDS.find(([word]) => title.includes(word))?.[1] ?? '',
  source,
  ...period,
  ...(category === '채용' && { kind: 'staff' }),
});

/// GLC: 고정 공지와 일반 공지는 칸 구조가 같아 똑같이 읽는다
function parseGlc(html, savedDate) {
  const cell = (row, name) => byClass(row, name)[0]?.inner ?? '';
  return (html.match(/<tr\b[\s\S]*?<\/tr>/gi) ?? []).flatMap((row) => {
    const titleCell = cell(row, 'kboard-list-title');
    // 공지 번호는 제목 링크의 uid=. 첫 칸은 화면 번호나 "공지"라서 쓰지 않는다
    const id = Number(titleCell.match(/href="[^"]*[?&;]uid=(\d+)/)?.[1]);
    if (!id) return []; // 표의 머리글 줄
    return notice({
      id,
      title: toText(
        cell(titleCell, 'kboard-default-cut-strings')
          .replace(/<span class="kboard-comments-count">[\s\S]*?<\/span>/g, ''), // 댓글 수는 뺀다
      ),
      category: toText(cell(row, 'kboard-list-category1')),
      date: toDate(toText(cell(row, 'kboard-list-date')), savedDate),
      link: `https://glc.yonsei.ac.kr/?kboard_content_redirect=${id}`,
      source: 'GLC',
    });
  });
}

/// 연세대 공지사항: 공지마다 <li> 하나. 신청 기간이 있으면 같이 읽는다
function parseYonsei(html, savedDate) {
  const links = [...html.matchAll(/<a\b[^>]*\/bbs\/sc\/58\/(\d+)\/artclView\.do[^>]*>/gi)];
  // 링크가 든 <li>부터 다음 공지의 <li>까지가 한 건이다
  const starts = links.map((m) => Math.max(0, html.lastIndexOf('<li', m.index)));
  return links.flatMap((link, i) => {
    if (i > 0 && starts[i] === starts[i - 1]) return []; // 한 공지에 링크가 두 개
    const item = html.slice(starts[i], starts.find((s) => s > starts[i]) ?? html.length);
    const area = (word) =>
      byClass(item, 'date-area').map((e) => toText(e.inner)).find((t) => t.startsWith(word))?.slice(word.length) ?? '';
    const titleBox = byClass(item, 'title')[0]?.inner ?? '';
    const title = toText(titleBox.match(/<strong\b[^>]*>([\s\S]*?)<\/strong>/i)?.[1] ?? '');
    const type = toText(byClass(item, 'typeCl')[0]?.inner ?? '');
    // 분류 자리에 캠퍼스 이름(신촌/국제)이 나오면 제목으로 정한다
    const isCampus = type.split(/[/·,\s]+/).every((t) => /^(신촌|국제|의료원|미래|원주)?(캠퍼스)?$/.test(t));
    const period = area('기간');
    const [first, second] = datesIn(period);
    const onlyEnd = first && !second && period.indexOf('~') < period.search(/\d{4}/) && period.includes('~');
    const start = onlyEnd ? undefined : first;
    const end = onlyEnd ? first : second;
    return notice({
      id: 1000000 + Number(link[1]),
      title,
      category: isCampus ? (title.includes('장학') ? '장학' : '학사') : type,
      date: toDate(area('작성일').replace(/^[\s:]+/, ''), savedDate),
      link: `https://www.yonsei.ac.kr/bbs/sc/58/${link[1]}/artclView.do`,
      source: '연세대',
      ...(start && { start }),
      ...(end && { end }),
    });
  });
}

/// 응용정보공학전공: 사이트가 쓰는 공지 자료(JSON 배열)를 브라우저로 저장한 것
function parseAie(text) {
  let items;
  try {
    items = JSON.parse(text.replace(/^\uFEFF/, ''));
  } catch {
    return [];
  }
  if (!Array.isArray(items)) return [];
  return items.flatMap(({ id, title, createdAt }) => {
    if (!Number.isInteger(Number(id)) || !Number(id)) return [];
    const at = new Date(createdAt);
    return notice({
      id: 100000 + Number(id),
      title: toText(String(title ?? '')),
      category: '전공',
      date: Number.isNaN(at.getTime()) ? '' : ymd(at),
      link: `https://aie.yonsei.ac.kr/announcement/${id}`,
      source: '응용정보공학',
    });
  });
}

/// 전공 홈페이지 네 곳 (문화미디어 · 바이오생활공학 · 국제통상 · 한국언어문화교육)
function parseMajor(html, { source, url, offset }) {
  return (html.match(/<tr\b[\s\S]*?<\/tr>/gi) ?? []).flatMap((row) => {
    const a = byClass(row, 'c-board-title').find((e) => /^<a\b/i.test(e.tag));
    const no = a?.tag.match(/[?&;]articleNo=(\d+)/)?.[1];
    if (!no) return [];
    // 고정 공지 앞에 붙는 "공지" 표시는 제목이 아니다
    const title = toText(a.inner.replace(/<span\b[^>]*c-board-top-num-m[^>]*>[\s\S]*?<\/span>/gi, ''));
    const info = byClass(row, 'c-board-info-m')[0]?.inner ?? '';
    const spans = [...info.matchAll(/<span\b[^>]*>([\s\S]*?)<\/span>/gi)].map((m) => toText(m[1]));
    return notice({
      id: offset + Number(no),
      title,
      category: '전공',
      date: toDate(spans[1] ?? '', ''),
      link: `${url}?mode=view&articleNo=${no}`,
      source,
    });
  });
}

/// 신청 기간이 말이 안 되면 비운다. 틀린 마감일로 "마감"이나 D-day를 보여 주는 것보다 모르는 편이 낫다
function dropOddPeriod(n) {
  const days = (from, to) => (new Date(to) - new Date(from)) / 86400000;
  const { start, end, ...rest } = n;
  const odd =
    (start && end && (days(start, end) > 366 || days(start, end) < 0)) || (end && n.date && days(n.date, end) < 0);
  return odd ? { notice: rest, odd: `${start ?? ''} ~ ${end}` } : { notice: n };
}

/// 넣을 공지 고르기. 번호가 이미 있으면 빼고, 같은 제목이 다른 곳에 있으면 넣지 않고 알려 준다
function pickFresh(notices, known) {
  const ids = new Set(known.map((n) => String(n.id)));
  const key = (n) => n.title.replace(/\s+/g, ' ').trim();
  const titles = new Map(known.map((n) => [key(n), n.source || 'GLC']));
  const fresh = [];
  const same = [];
  for (const n of notices) {
    if (!n.title || ids.has(String(n.id))) continue;
    ids.add(String(n.id));
    const elsewhere = titles.get(key(n));
    if (elsewhere && elsewhere !== n.source) {
      same.push({ notice: n, elsewhere });
      continue;
    }
    titles.set(key(n), n.source);
    fresh.push(n);
  }
  return { fresh, same };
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

/// 폴더에 있는 파일만 읽는다. 최근 공지만 남기고, 읽지 못한 것과 이상한 기간은 알려 준다
function readAll(folder, since) {
  const recent = [];
  let files = 0;
  for (const { file, source, parse } of BOARDS) {
    const full = path.join(folder, file);
    if (!fs.existsSync(full)) {
      // Windows는 확장자를 숨겨서 glc-list.html.html로 저장되기 쉽다
      const doubled = full + path.extname(full);
      if (fs.existsSync(doubled)) console.warn(`${path.basename(doubled)} 파일이 있습니다. 이름을 ${file}로 바꿔 주세요.`);
      continue;
    }
    files++;
    const read = parse(fs.readFileSync(full, 'utf8'), ymd(fs.statSync(full).mtime));
    const all = [...new Map(read.map((n) => [n.id, n])).values()]; // 고정 공지는 두 번 나올 수 있다
    if (all.length === 0) {
      console.warn(`${source}: ${file}에서 공지를 찾지 못했습니다. 목록 페이지를 저장한 파일인지 확인해 주세요.`);
      continue;
    }
    const inTime = all.filter((n) => n.date >= since); // 날짜를 못 읽으면 ""라서 빠진다
    console.log(`${source}: 읽은 공지 ${all.length}건 → 최근 ${COLLECT_DAYS}일(${since}부터) ${inTime.length}건`);
    const broken = all.filter((n) => !n.date || !n.title);
    if (broken.length) console.warn(`  제목이나 날짜를 읽지 못한 공지: ${broken.map((n) => n.id).join(', ')}`);
    for (const n of inTime) {
      const checked = dropOddPeriod(n);
      if (checked.odd) console.warn(`  신청 기간이 이상해서 비웠습니다: ${n.id} ${n.title} (${checked.odd}). 원문을 확인해 주세요.`);
      recent.push(checked.notice);
    }
  }
  if (files === 0) {
    const list = BOARDS.map((b) => `  ${b.file}  ← ${b.url}`).join('\n');
    throw new Guide(`${folder}에 읽을 파일이 없습니다. 브라우저에서 아래 주소를 열고 Ctrl+S(웹페이지, HTML만)로 저장하세요.\n${list}`);
  }
  return recent;
}

async function main() {
  const args = process.argv.slice(2);
  const dryRun = args.includes('--dry-run');
  const folder = args.find((a) => !a.startsWith('--')) ?? INBOX;
  const since = new Date();
  since.setDate(since.getDate() - COLLECT_DAYS);

  const recent = readAll(folder, ymd(since));
  const { fresh, same } = pickFresh(recent, dryRun ? [] : await call('GET'));
  for (const { notice: n, elsewhere } of same) {
    console.warn(`같은 제목이 ${elsewhere}에 있어 넣지 않았습니다: [${n.source}] ${n.title}`);
  }

  if (dryRun) {
    console.table(
      fresh.map(({ id, source, category, date, start = '', end = '', title }) => ({ id, source, category, date, start, end, title })),
    );
    console.log('--dry-run이라 서버에 넣지 않았습니다.');
    return;
  }
  for (const n of fresh) {
    await call('POST', n);
    console.log(`+ [${n.source} · ${n.category}] ${n.title}`);
  }
  console.log(`새로 넣은 공지 ${fresh.length}건 (이미 있던 공지 ${recent.length - fresh.length - same.length}건은 그대로)`);
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e instanceof Guide ? e.message : e);
    process.exitCode = 1;
  });
}

module.exports = { BOARDS, dropOddPeriod, pickFresh };
