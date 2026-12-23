# server — json-server (GET · POST · PATCH)

중간고사 `mock_server`와 같은 json-server **0.17.4**입니다. 기말에서는 **쓰기(POST/PATCH)를 씁니다.**

```bash
cd server
npm i            # 처음 한 번 (node_modules/는 git에 올리지 않음)
npm run mock     # http://localhost:3000/places
```

설치 없이 바로: `npx json-server@0.17.4 --watch db.json --port 3000 --host 0.0.0.0`
(버전을 꼭 붙이세요. 1.x는 id를 문자로 만들고 옵션이 다릅니다. 앱은 둘 다 읽긴 합니다.)

| 명령 | 하는 일 |
|---|---|
| `npm run mock` | 서버 켜기 (`--host 0.0.0.0`: 같은 Wi-Fi 실기기 접속 허용) |
| `npm run mock:slow` | 모든 응답 2초 지연 → 로딩 상태 확인 |
| `npm run reset` | `db.json`을 처음 상태(`db.seed.json`)로 되돌리기 |
| `npm run collect` | 브라우저로 저장한 `inbox/`의 파일에서 새 공지만 `/notices`에 넣기 (`-- --dry-run`: 넣지 않고 보기만) |
| `npm test` | 수집 스크립트 테스트 (지어낸 견본 `fixtures/`만 읽음) |

확인:

```bash
curl http://localhost:3000/places
curl -X POST http://localhost:3000/places -H 'Content-Type: application/json' \
  -d '{"title":"테스트","category":"기타","memo":"","rating":3}'
curl -X PATCH http://localhost:3000/places/1 -H 'Content-Type: application/json' -d '{"rating":4}'
```

- 앱에서 저장하면 `db.json` 파일이 **실제로 바뀝니다.** 커밋 전에 `npm run reset`으로 되돌릴지 정하세요.
- 앱 주소 설정은 `lib/config.dart` 한 곳에서 합니다(에뮬레이터 `10.0.2.2`, 실기기 PC IP).
- 실제 개인정보(이름·전화·학번)는 `db.json`에 넣지 않습니다.

## 새 공지 모으기

학교 사이트에는 프로그램으로 접속하지 않습니다. 브라우저에서 아래 주소를 열고 Ctrl+S(웹페이지, HTML만)로 `server/inbox/`에 저장하면 스크립트가 그 파일을 읽습니다. 있는 파일만 읽고, 없는 파일은 건너뜁니다. `inbox/`는 커밋하지 않습니다.

| 저장할 이름 | 올라온 곳 | 주소 |
|---|---|---|
| `glc-list.html` | GLC | https://glc.yonsei.ac.kr/notice/?mod=list |
| `yonsei-list.html` | 연세대 | https://www.yonsei.ac.kr/sc/254/subview.do |
| `aie-notices.json` | 응용정보공학 | https://aie.yonsei.ac.kr/api/notices/ |
| `major-cm.html` | 문화미디어 | https://glccm.yonsei.ac.kr/cm/community/infoNoticeBoard.do |
| `major-bio.html` | 바이오생활공학 | https://bioliving.yonsei.ac.kr/biolife/board/notice.do |
| `major-inco.html` | 국제통상 | https://glcic.yonsei.ac.kr/inco/news/notiBoard.do |
| `major-klce.html` | 한국언어문화교육 | https://glcke.yonsei.ac.kr/klce/notice/notice.do |

1. `npm run collect -- --dry-run`으로 먼저 봅니다. 신청 기간이 이상하거나(시작이 끝보다 1년 넘게 앞섬, 끝이 작성일보다 앞) 같은 제목이 다른 곳에 있으면 알려 줍니다.
2. `npm run mock`을 켜 둔 채 `npm run collect`로 `db.json`에 넣습니다.
3. 아이폰 앱과 데모 사이트에도 보이게 하려면 `db.json`의 새 공지를 `db.seed.json`의 notices에도 옮기고, 저장소 폴더에서 `node tool/make_demo_data.js`와 `dart format lib/data/demo_data.dart`를 실행한 뒤 커밋하고 push합니다. 내 조건(profile) · 지원 예정(plans)은 옮기지 않습니다.
