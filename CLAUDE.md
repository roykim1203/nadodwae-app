@AGENTS.md
@docs/goal.md
@docs/menu.md

## 나도돼 작업 메모 (Claude Code용)

- 앱: 나도돼 — GLC 학과 공지를 모아, 내 조건(전공 · 학기 · 평점 · 어학)으로 지원 가능 여부를 판정해 보여 준다.
- 새 패키지 추가 금지: Flutter(pubspec.yaml)와 npm(server/package.json) 둘 다. provider · http · json-server만 쓴다. Firebase 금지.
- 앱(Flutter)은 학교 사이트를 직접 부르지 않는다. 학교 사이트는 server/collect.js만 읽는다.
- /notices는 수집 스크립트가 쓰는 데이터, /details · /conditions는 손으로 정리한 데이터다. 수집 스크립트는 /details · /conditions를 건드리지 않고, 이미 있는 공지도 고치지 않는다.
- 판정은 lib/logic/judge.dart의 순수 함수 한 곳에서만 한다. 화면에서 판정 규칙을 다시 쓰지 않는다.
- AI 기능은 "준비한 답 + 로딩"(lib/config.dart의 aiMockDelay)으로만 보여 주고, 화면에 "AI가 만든 후보 · 준비한 예시 답변"이라고 표시한다. 판정에는 쓰지 않는다. API 키는 앱과 저장소 어디에도 두지 않는다.
- 실명 · 학번 · 연락처는 코드 · 데이터 · 커밋 어디에도 넣지 않는다.

## 세션 시작과 끝 (교수님 가이드의 '목표 관리 봇')

- 시작: docs/goal.md · docs/menu.md · `git log --oneline -10` · docs/progress.md를 읽고, 남은 일 3개를 작은 순서로 제안한 뒤 오늘 할 1개를 묻는다.
- 작업 중: 한 번에 변경 하나만 한다. 목표에서 벗어난 요청이면 "필수 5단계 중 어디에 해당하나요?"라고 되묻는다.
- 끝: docs/goal.md의 단계별 상태(완료 / 진행 / 남음)를 갱신하고, 발표에서 말할 근거 1개를 docs/evidence.md에 적고, 커밋하고 push한다.

## 커밋 (AGENTS.md + 교수님 가이드의 과정 기록 규칙)

- 변경 하나가 끝나면 flutter analyze → flutter test → flutter build web. 셋 다 통과하면 다음 작업을 시작하기 전에 바로 커밋한다. 하나라도 실패하면 커밋하지 않고 먼저 고친다.
- 커밋 첫 줄: `<feat|fix|docs|test>: <무엇을> - <왜> (build OK)`. 커밋 하나에는 변경 하나만.
- 마지막 줄 AI 기록(`AI: Claude Code / 받아들임: … / 고침: … / 버림: …`)은 커밋 전에 초안을 나에게 보여 주고, 내가 확인하거나 고치면 그대로 커밋한다.
- 커밋마다 docs/progress.md에 한 줄을 더한다. 작업을 마칠 때 git push한다.
- 한 단계가 끝나면 멈추고, 바꾼 파일과 내가 확인할 방법을 보고한다.
