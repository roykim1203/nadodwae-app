@AGENTS.md
@docs/goal.md
@docs/menu.md
@docs/design.md

## 나도돼 작업 메모 (Claude Code용)

- 앱: 나도돼 — GLC 학과 공지를 모아, 내 조건(전공 · 학기 · 평점 · 어학)으로 지원 가능 여부를 판정해 보여 준다.
- 새 패키지 추가 금지: Flutter(pubspec.yaml)와 npm(server/package.json) 둘 다. provider · http · json-server만 쓴다. Firebase 금지.
- 학교 사이트에는 앱도 스크립트도 프로그램으로 접속하지 않는다(사이트가 403으로 막는다). server/collect.js는 사람이 브라우저로 저장한 server/inbox/의 파일(GLC · 연세대 · 전공 홈페이지 다섯 곳)만 읽는다. 브라우저인 척 접속 정보를 바꾸는 우회는 하지 않는다. server/inbox/는 커밋하지 않는다(저장한 페이지에 다운로드 보안 토큰이 들어 있다).
- /notices는 모은 공지다. 새 공지는 수집 스크립트가 저장한 파일에서 읽어 넣는다(12/23까지의 연세대 · 전공 홈페이지 공지는 채팅 AI가 옮긴 것이다). /details · /conditions와 /notices의 kind · summary · dates는 채팅 AI가 원문을 읽고 정리한 데이터다. 수집 스크립트는 /details · /conditions를 건드리지 않고, 이미 있는 공지도 고치지 않는다. 시드(server/db.seed.json)를 고치면 node tool/make_demo_data.js로 데모 데이터도 다시 만든다.
- 데모 모드(아이폰 · 웹)는 GitHub Pages의 feed.json에서 최신 공지를 읽는다. tool/make_feed.js가 시드에서 공지 자료 네 가지만 뽑아 만든다. 누구나 볼 수 있는 파일이라 profile · plans · settings는 넣지 않는다(node --test tool/make_feed.test.js로 확인).
- 판정은 lib/logic/judge.dart의 순수 함수 한 곳에서만 한다. 화면에서 판정 규칙을 다시 쓰지 않는다.
- AI 기능은 "준비한 답 + 로딩"(lib/config.dart의 aiMockDelay)으로만 보여 주고, 화면에 "AI가 만든 후보 · 준비한 예시 답변"이라고 표시한다. 판정에는 쓰지 않는다. API 키는 앱과 저장소 어디에도 두지 않는다.
- 실명 · 학번 · 연락처는 코드 · 데이터 · 커밋 어디에도 넣지 않는다.
- 화면을 만들거나 고칠 때는 docs/design.md를 따른다. 색과 글꼴은 lib/theme.dart 한 곳에서만 정하고, 화면 코드에 색 값을 직접 쓰지 않는다.

## 세션 시작과 끝 (교수님 가이드의 '목표 관리 봇')

- 시작: docs/goal.md · docs/menu.md · `git log --oneline -10` · docs/progress.md를 읽고, 남은 일 3개를 작은 순서로 제안한 뒤 오늘 할 1개를 묻는다.
- 작업 중: 한 번에 변경 하나만 한다. 목표에서 벗어난 요청이면 "필수 5단계 중 어디에 해당하나요?"라고 되묻는다.
- 끝: docs/goal.md의 단계별 상태(완료 / 진행 / 남음)를 갱신하고, 발표에서 말할 근거 1개를 docs/evidence.md에 적고, 커밋하고 push한다.

## 커밋 (AGENTS.md + 교수님 가이드의 과정 기록 규칙)

- 변경 하나가 끝나면 flutter analyze → 테스트 → flutter build web. 셋 다 통과하면 다음 작업을 시작하기 전에 바로 커밋한다. 하나라도 실패하면 커밋하지 않고 먼저 고친다.
- 테스트는 `pwsh -File tool/test_chrome.ps1`로 돌린다(저장소 폴더에서). AGENTS.md와 교수님 가이드의 `flutter test`도 이 PC에서는 이 스크립트로 대신한다(AGENTS.md는 교수님 파일이라 고치지 않는다). 이 PC에서는 flutter_tester.exe가 Windows 스마트 앱 컨트롤에 막히고 Windows PowerShell 5.1은 스크립트 실행이 막혀 있어서다. 스마트 앱 컨트롤 · 실행 정책 · Flutter SDK는 바꾸지 않는다. 종료 코드 0이 통과, 1이 실패, 124가 시간 초과다.
- macos/Flutter/GeneratedPluginRegistrant.swift는 빌드할 때마다 내용 없이 바뀐 것으로 보이니 커밋에 넣지 않는다.
- 커밋 첫 줄: `<feat|fix|docs|test|chore>: <무엇을> - <왜> (build OK)`. chore는 도구 · 설정 파일만 바꿀 때. 커밋 하나에는 변경 하나만.
- 마지막 줄 AI 기록(`AI: Claude Code / 받아들임: … / 고침: … / 버림: …`)은 커밋 전에 초안을 나에게 보여 주고, 내가 확인하거나 고치면 그대로 커밋한다.
- 커밋마다 docs/progress.md에 한 줄을 더한다. 작업을 마칠 때 git push한다.
- 한 단계가 끝나면 멈추고, 바꾼 파일과 내가 확인할 방법을 보고한다.
