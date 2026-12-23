# progress.md — 커밋마다 한 줄 진행 기록

> 형식: `날짜 · 커밋 요약 · 확인한 것(analyze/test/build) · 다음 할 일`

| 날짜 | 한 일 | 확인 | 다음 |
|---|---|---|---|
| (예) 12/10 | 시작 템플릿 복사, 앱 실행 확인 | analyze ✓ test ✓ build web ✓ | 도메인 이름 바꾸기 |
| 12/22 | goal·menu·CLAUDE.md 작성, 시드 데이터 교체 | analyze ✓ test ✓ (8개, Chrome으로 실행 — flutter_tester.exe가 Windows 스마트 앱 컨트롤에 막힘) build web ✓ | 도메인 이름 바꾸기 (Place → Notice) |
| 12/22 | pub get이 바꾼 설정 반영 (분석 제외 폴더 · 패키지 잠금) | analyze ✓ test ✓ (8개, Chrome으로 실행) build web ✓ | Chrome 테스트 스크립트 만들기 |
| 12/22 | Chrome 테스트 스크립트 추가 (tool/test_chrome.ps1) | analyze ✓ test ✓ (8개, 새 스크립트로 실행) build web ✓ | 도메인 이름 바꾸기 (Place → Notice) |
| 12/22 | 화면 구조 결정 (탭 4→3, 종 → 받은 알림, 비운 칸 = 확인 필요) | analyze ✓ test ✓ (8개) build web ✓ | 디자인 규칙 · 글꼴 파일 넣기 |
| 12/22 | 디자인 규칙(design.md) · Paperlogy 글꼴 파일 · 작업 규칙(CLAUDE.md) 추가 | analyze ✓ test ✓ (8개) build web ✓ | 앱 테마 적용 (lib/theme.dart) |
| 12/22 | 앱 테마 적용 (lib/theme.dart, Paperlogy 글꼴) | analyze ✓ test ✓ (13개 = 기존 8 + 테마 5) build web ✓ | 도메인 이름 바꾸기 (Place → Notice) |
| 12/22 | 수집 방식 변경 (RSS 자동 접속 → 브라우저로 저장한 목록 페이지) | analyze ✓ test ✓ (13개) build web ✓ | 수집 스크립트 만들기 (server/collect.js) |
| 12/22 | 수집 스크립트 추가 (server/collect.js, 저장한 목록 페이지에서 새 공지만 넣기) | analyze ✓ test ✓ (13개) build web ✓ · 견본 3줄 · 원본 34줄 dry-run ✓ | Place → Notice, 공지 목록 화면 |
| 12/22 | 장소 데이터를 공지로 바꾸기 (Place → Notice, 앱은 읽기만) | analyze ✓ test ✓ (16개) build web ✓ | 공지 목록 화면 |
| 12/22 | 공지 목록 화면 (남색 띠 · 공지 카드 · 분류 칩 · 채용 숨김) | analyze ✓ test ✓ (21개) build web ✓ | 상세 · 폼 · AI 카드 정리 |
| 12/23 | 앱 이름과 첫 화면 문구를 나도돼로 (탭 제목 · 띠 문구) | analyze ✓ test ✓ (21개) build web ✓ | 2단계 (폼 · 상세 · AI 카드는 2~4단계에서 새로 만들기) |
| 12/23 | 휴대폰 앱 이름을 나도돼로 (Android · iOS · macOS, iOS 번들 ID) | analyze ✓ test ✓ (21개) build web ✓ · 아이폰 빌드는 맥북에서 확인 예정 | 2단계 (폼 · 상세 · AI 카드는 2~4단계에서 새로 만들기) |
| 12/23 | 판정 규칙 (lib/logic/judge.dart) · 모델 4개 · /details · /conditions · /profile · /majors 읽기 | analyze ✓ test ✓ (51개 = 기존 21 + 새 30) build web ✓ | 목록에 판정 배지 붙이기 |
| 12/23 | 목록 배지 (판정 · 이유 · D-day, 안 되는 공지 숨기기, 내 조건 카드) | analyze ✓ test ✓ (57개) build web ✓ | 상세 화면 (판정 카드 · 조건 줄 · 원문 근거) |
| 12/23 | 상세 화면 (판정 카드 · 조건 줄 · 신청 기간 · 원문 근거 · 링크 복사) | analyze ✓ test ✓ (68개) build web ✓ | 3단계 (내 조건 화면 · 지원 예정) |
| 12/23 | 내 조건 화면 (입력 검증 · PATCH /profile · 저장 뒤 다시 판정과 바뀐 공지 안내) | analyze ✓ test ✓ (79개) build web ✓ | 배지 뒤집기 |
| 12/23 | 배지 뒤집기 (판정이 바뀐 배지만 420ms 한 번, 움직임 줄이기면 바로 바뀜) | analyze ✓ test ✓ (82개) build web ✓ | 다크패턴 예시와 앱 설정 시트 |
| 12/23 | 다크패턴 예시(미리 체크된 선택)와 앱 설정 시트, ☰ 서랍 없앰 | analyze ✓ test ✓ (88개) build web ✓ | 4단계 (지원 예정 · 받은 알림 · 새 공지 확인 · 아래 탭) |
| 12/23 | 화면 확인에서 찾은 것 고침 (움직임 줄이기를 켠 직후에도 바로 닫힘, 다크패턴 제목 줄바꿈) | analyze ✓ test ✓ (88개) build web ✓ | 4단계 (지원 예정 · 받은 알림 · 새 공지 확인 · 아래 탭) |
| 12/23 | 아이폰 최소 버전을 iOS 15로 (맥북 Xcode 27이 iOS 15 이상만 빌드) | analyze ✓ test ✓ (88개) build web ✓ · 아이폰 빌드는 맥북에서 확인 예정 | 아래 탭 · 지원 예정 |
| 12/23 | 아래 탭 3개(공지 · 지원 예정 · 내 조건)와 지원 예정 화면 (GET · POST · DELETE /plans, 마감 가까운 순) | analyze ✓ test ✓ (98개) build web ✓ | 새 공지 확인과 배너 |
| 12/23 | 새 공지 확인(기본 5분, POLL_SECONDS)과 배너, 시연 버튼 "새 공지 도착" | analyze ✓ test ✓ (106개) build web ✓ | 받은 알림과 알림 설정 |
| 12/23 | 받은 알림 화면(마감 7일 이내 · 새 공지 · 판정 바뀜)과 종, 알림 설정(PATCH /settings) | analyze ✓ test ✓ (119개) build web ✓ | AI 조건 후보 |
| 12/23 | AI 조건 후보 (조건 미정리 공지 상세, 준비한 답 + 5초 로딩, 판정에는 쓰지 않음), 데모에만 2259 추가 | analyze ✓ test ✓ (125개) build web ✓ | 쓰지 않는 템플릿 정리 |
| 12/23 | 쓰지 않는 템플릿 정리(TODO 화면 · 이름 붙은 라우트), 폭 390 화면 확인(담기 · 새 공지 배너 · 판정 바뀜 · AI 후보) | analyze ✓ test ✓ (125개) build web ✓ | 5단계 |
| 12/23 | 실기기에서 찾은 불편 ① 화면 전환을 아이폰 방식으로 (오른쪽에서 밀려 들어오고, 왼쪽 끝을 밀면 뒤로), 제목 Hero 없앰 | analyze ✓ test ✓ (128개) build web ✓ | 숫자 입력 확인 버튼 · 설정 위치 |
| 12/23 | 실기기에서 찾은 불편 ② 숫자 키패드 위 "확인" 막대, 아래 탭 4개(공지 · 일정 · 내 조건 · 설정)와 설정 한 화면, 새로고침은 아래로 당기기, 바텀 시트 2개 없앰 | analyze ✓ test ✓ (131개) build web ✓ | 연세대 · GLC · 전공 공지 모아 보기 |
| 12/23 | 실기기에서 찾은 불편 ③ 공지 세 곳(연세대 30 · GLC 20 · 응용정보공학전공 11)을 한 목록에, 맨 위 4칸으로 나누기, 소속 조건(glc)과 공지에 적힌 마감 · 행사일 판정, 조건 정리 11건, 데이터를 누가 정리했는지 사실대로 고침 | analyze ✓ test ✓ (145개) build web ✓ | 일정 달력 |
| 12/23 | 실기기에서 찾은 불편 ④ 일정 탭에 한 달 달력(마감일만, 담은 공지는 노란 점), 고른 날의 마감 · 다가오는 마감 5건 · 지원 예정을 한 화면에 | analyze ✓ test ✓ (154개) build web ✓ | 앱 아이콘과 시작 화면 |
| 12/23 | 실기기에서 찾은 불편 ⑤ 앱 아이콘(남색 바탕의 "돼" + 체크), 남색 시작 화면 "나도 돼?" → 체크(1.15초, 누르면 건너뜀, 움직임 줄이기면 없음) | analyze ✓ test ✓ (158개) build web ✓ | 폭 390 화면 확인, 사용자 테스트 |
| 12/23 | 테스트 스크립트 기본 제한 180초 → 300초 (테스트가 158개로 늘어 180초를 넘김) | analyze ✓ test ✓ (158개) build web ✓ | 사용자 테스트 |
| 12/23 | GitHub Pages 배포 설정 (데모 모드, 친구가 휴대폰 브라우저로 써 보게), 검색에 나오지 않게 noindex, 교수님 가이드는 올리지 않음 | analyze ✓ test ✓ (158개) build web ✓ | 사용자 테스트 |
| 12/23 | 아이폰에서 찾은 문제 ① ② 상세에 핵심 내용과 일정(채팅 AI가 원문 61건을 읽고 줄임), 신청하지 않는 공지는 "안내"로 구분, 조건 정리 11건 → 30건, 수집한 채용 공지는 staff로 넣기 | analyze ✓ test ✓ (164개) build web ✓ | 달력에 안내와 행사 일정 |
| 12/23 | 아이폰에서 찾은 문제 ② 이어서: 달력에 안내와 행사 일정(회색 빈 점, 점은 합쳐서 3개), 고른 날을 마감과 일정으로 나누기, 다가오는 일정 3건 | analyze ✓ test ✓ (169개) build web ✓ | 원문 바로 열기 |
| 12/23 | 아이폰에서 찾은 문제 ① 이어서: 상세에 "원문 열기"(아이폰은 MethodChannel + Swift, 웹은 새 탭, 못 열면 링크 복사). iOS 빌드는 맥북에서 확인 예정 | analyze ✓ test ✓ (174개) build web ✓ | 내 조건을 휴대폰에 저장 |
| 12/23 | 아이폰에서 앱을 껐다 켜도 내 조건 · 지원 예정 · 알림 설정이 남게 휴대폰에 저장, 설정에 "내 조건 지우기"(한 번 더 묻기). iOS는 맥북에서 확인 예정 | analyze ✓ test ✓ (181개) build web ✓ | 꺼 두어도 오는 마감 알림 |
| 12/23 | 아이폰에서 찾은 문제 ③ 앱을 꺼 두어도 오는 마감 알림(휴대폰에 예약, 담은 공지 3일 전 · 1일 전 · 당일, 지원할 수 있는 공지 3일 전, 최대 60개), 설정 스위치와 권한 안내, 시연용 10초 뒤 알림. iOS는 맥북에서 확인 예정 | analyze ✓ test ✓ (192개) build web ✓ | 맥북에서 iOS 확인, 사용자 테스트 |
| 12/23 | 테스트 스크립트 기본 제한 300초 → 600초 (테스트가 192개로 늘어 359초 걸림) | analyze ✓ test ✓ (192개) build web ✓ | 맥북에서 iOS 확인, 사용자 테스트 |
