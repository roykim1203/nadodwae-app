# 나도돼

**"이 공지, 나도 돼?"에 답하는 앱.** 연세대 글로벌인재대학(GLC) 학생이 볼 공지를 한곳에 모으고, 내 조건으로 지원할 수 있는지 미리 판정해 보여 줍니다.

- 데모: **https://roykim1203.github.io/nadodwae-app/** (설치 없이 브라우저에서 열립니다)
- 학생 개인 프로젝트 · 학교 공식 앱이 아니에요

목차: [1. 앱 소개](#1-앱-소개) · [2. 문제와 목적](#2-문제와-목적) · [3. 사용 기술](#3-사용-기술) · [4. 설계와 구현](#4-설계와-구현) · [5. 검증과 고찰](#5-검증과-고찰) · [6. 실행 방법](#6-실행-방법) · [7. 참고 자료와 AI 사용 기록](#7-참고-자료와-ai-사용-기록)

---

## 1. 앱 소개

나도돼는 연세대 · GLC · 전공 홈페이지의 공지를 한 목록에 모읍니다. 전공 · 학기 · 평점 · 어학 점수를 한 번 적어 두면, 공지마다 "지원 가능 · 확인 필요 · 미해당" 같은 배지가 붙습니다. 공지를 열면 어떤 조건이 맞는지와 원문의 근거 문장을 볼 수 있습니다. 지원할 공지는 담아 두고 마감을 달력에서 챙깁니다. 판정은 참고용이라서, 신청하기 전에 원문을 바로 열어 확인하게 했습니다.

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/screenshots/app/list.png" alt="공지 목록: 지원 가능 6건 · 확인 필요 26건 · 안내 7건으로 나뉘고, 지원할 수 있는 공지가 먼저 보인다" width="240"><br><sub>공지 목록: 열지 않아도 보이는 판정</sub></td>
    <td align="center" width="33%"><img src="docs/screenshots/app/detail.png" alt="공지 상세: 조건 4개를 모두 충족해 지원 가능" width="240"><br><sub>상세: 판정과 핵심 내용</sub></td>
    <td align="center" width="33%"><img src="docs/screenshots/app/schedule.png" alt="일정: 12월 달력에서 28일의 마감 4건을 보고 있다" width="240"><br><sub>일정: 마감이 몰린 날</sub></td>
  </tr>
</table>

화면에 보이는 학기 · 평점 · 점수는 시연용으로 지어낸 값입니다.

---

## 2. 문제와 목적

**누구의 어떤 순간인가.** GLC 학부생이 장학 · 교환학생 · 전공 신청 공지를 열어, 적힌 자격을 내 성적과 하나씩 맞춰 보다가 귀찮아서 닫는 순간입니다. 그렇게 지원할 수 있었던 공지를 놓칩니다.

**근거** (2026.12.21 GLC 공지 게시판에서 확인)

- 게시판에 글이 2,045건 쌓여 있고, 목록 위에 고정 공지 14건이 먼저 나옵니다.
- 학생용 공지 사이에 교원 채용 공고가 섞여 있습니다.
- 지원 자격은 제목이 아니라 본문에 있습니다. 12/17 교환학생 모집 공지는 학기 수료, 평점 2.8/4.3, TOEFL iBT 79점, 졸업 예정 시기 조건을 본문까지 읽어야 알 수 있습니다.

**목적.** 공지를 하나씩 열어 맞춰 보던 일을, 미리 판정한 배지와 원문 근거로 바꿉니다.

**이뤘는지 판단하는 기준**

| 기준 | 지금 |
|---|---|
| 사용자 3명 중 2명이 공지 5개의 지원 가능 여부를 앱으로 1분 안에 말한다 | 2명이 써 봤고 두 명 모두 1분 안에 5개 중 4개 정도. 목표는 3명 중 2명이 5개 모두였으므로 다 이루지는 못함 |
| 비워 둔 칸 때문에 "미해당"이 되는 공지가 0건이다 | 0건 ([판정 테스트](test/judge_test.dart#L198-L208)로 확인) |

기준 전체는 [goal.md](docs/goal.md) 3절에 있습니다.

**중간고사 앱과 달라진 점**

1. 보여 주기 → **판정**. 정보를 보여 주고 끝내지 않고, 내가 되는지까지 답합니다.
2. GET만 → **읽기 · 쓰기**. 내 조건과 알림 설정을 고치고(PATCH), 지원 예정에 담고(POST) 뺍니다(DELETE).
3. 달력 시제품 → **아이폰에 설치해 쓰는 앱**. 앱을 꺼 두어도 오도록 마감 알림을 휴대폰에 예약합니다.

---

## 3. 사용 기술

Flutter 3.47.8 · Dart 3.13. 앱에 더한 패키지는 [`provider`와 `http`](pubspec.yaml) 두 개, 서버는 json-server 0.17.4 하나입니다.

| 기술 | 어디에 썼나 | 무엇을 하나 |
|---|---|---|
| Future · async/await | [notice_repository.dart 154~155줄](lib/data/notice_repository.dart#L154-L155) | 서버 응답을 `await`로 기다립니다. 5초가 넘으면 오류로 봅니다 |
| | [notice_view_model.dart 133~148줄](lib/viewmodels/notice_view_model.dart#L133-L148) | 공지 · 정리 · 조건을 `Future.wait`로 한꺼번에 읽습니다 |
| StatelessWidget | [notice_detail_screen.dart 32줄](lib/screens/notice_detail_screen.dart#L32) | 상세 화면. 받은 공지와 공유 상태를 그리기만 합니다 |
| StatefulWidget | [notice_list_screen.dart 53~66줄](lib/screens/notice_list_screen.dart#L53-L66) | 고른 칸 · 판정 칩 · 정렬 · 분류처럼 이 화면에서만 바뀌는 값을 가집니다 |
| Form 검증 | [profile_form_screen.dart 20~39줄](lib/screens/profile_form_screen.dart#L20-L39) | 검증 규칙. 평점은 0.0~4.3, 비운 칸은 통과합니다 |
| | [같은 파일 196~200줄](lib/screens/profile_form_screen.dart#L196-L200) · [122~129줄](lib/screens/profile_form_screen.dart#L122-L129) | `Form`과 저장할 때의 검사. 틀린 칸이 보이게 올려 줍니다 |
| FutureBuilder 4상태 | [notice_list_screen.dart 160~161줄](lib/screens/notice_list_screen.dart#L160-L161) · [319~332줄](lib/screens/notice_list_screen.dart#L319-L332) | 로딩 · 오류 · 빈 목록 · 데이터를 나눠 그립니다 |
| Provider | [main.dart 57~88줄](lib/main.dart#L57-L88) | 상태를 앱 맨 위에 한 번 올립니다 |
| | [notice_list_screen.dart 152~154줄](lib/screens/notice_list_screen.dart#L152-L154) · [profile_view_model.dart 42~46줄](lib/viewmodels/profile_view_model.dart#L42-L46) | 화면은 `watch`로 읽고, 바꾸는 일은 ViewModel이 하고 `notifyListeners()`로 알립니다 |
| json-server GET | [notice_repository.dart 68~87줄](lib/data/notice_repository.dart#L68-L87) | 공지 · 정리 · 조건 · 전공 · 내 조건 · 설정 읽기 |
| json-server POST | [notice_repository.dart 110~122줄](lib/data/notice_repository.dart#L110-L122) | 지원 예정에 담기 |
| json-server PATCH | [notice_repository.dart 89~105줄](lib/data/notice_repository.dart#L89-L105) | 내 조건 · 알림 설정 고치기 |
| json-server DELETE | [notice_repository.dart 124~127줄](lib/data/notice_repository.dart#L124-L127) | 지원 예정에서 빼기 |

---

## 4. 설계와 구현

### 아키텍처

화면은 서버를 모릅니다. ViewModel에 부탁하고, 서버와 이야기하는 곳은 Repository 한 층뿐입니다. 그래서 데모 모드와 테스트에서는 Repository만 바꿔 끼웁니다([main.dart 34~38줄](lib/main.dart#L34-L38)).

```mermaid
flowchart TB
    UI["<b>화면</b> · lib/screens<br/>NoticeListScreen 공지<br/>NoticeDetailScreen 상세<br/>ProfileFormScreen 내 조건<br/>ScheduleScreen 일정<br/>AlertsScreen 받은 알림"]
    VM["<b>ViewModel</b> · lib/viewmodels<br/>NoticeViewModel<br/>ProfileViewModel<br/>PlanViewModel<br/>SettingsViewModel"]
    AL["<b>알림 ViewModel</b><br/>AlertViewModel<br/>ReminderViewModel"]
    J["<b>판정 규칙</b><br/>judge.dart<br/>순수 함수"]
    R["<b>NoticeRepository</b><br/>추상 클래스"]
    H["<b>HttpNoticeRepository</b><br/>기본"]
    M["<b>MemoryNoticeRepository</b><br/>데모 모드"]
    JS[("json-server<br/>db.json")]
    F["feed.json<br/>GitHub Pages"]
    B["<b>DeviceBridge</b><br/>MethodChannel · 아이폰<br/>저장 · 원문 열기 · 알림 예약"]

    UI <-->|"부탁하기 · notifyListeners"| VM
    VM --> J
    VM -.->|"바뀌면 알림"| AL
    VM --> R
    R --> H
    R --> M
    H <-->|"GET · POST<br/>PATCH · DELETE"| JS
    M -->|"GET 최신 공지"| F
    M -->|"내 조건 저장"| B
    AL -->|"마감 알림 예약"| B
```

- `AlertViewModel`과 `ReminderViewModel`은 Repository를 부르지 않습니다. 다른 ViewModel이 바뀌는 것을 듣고 알림을 정합니다.
- 판정은 [judge.dart](lib/logic/judge.dart#L74-L129) 한 곳에서만 합니다. 화면 · 서버 · 시계를 모르는 순수 함수라서, 같은 값을 넣으면 늘 같은 답이 나옵니다.
- [DeviceBridge](lib/data/device_bridge.dart)는 새 패키지 없이 아이폰 기능을 쓰는 다리입니다. 상세 화면의 "원문 열기"도 이것을 씁니다. 반대쪽은 [AppDelegate.swift](ios/Runner/AppDelegate.swift)입니다.

### 데이터 흐름

예시: 내 조건의 평점을 3.2에서 2.7로 고칠 때.

```mermaid
flowchart LR
    A["① 가져오기<br/>/notices · /details · /conditions<br/>/profile 평점 3.2"]
    B["② 정리<br/>JSON을 모델로 · 최신순<br/>judge로 판정"]
    C["③ 보여 주기<br/>교환학생 모집<br/>지원 가능"]
    D["④ 쓰기<br/>Form 검증 뒤 PATCH /profile<br/>평점 2.7"]
    E["⑤ 공유<br/>notifyListeners<br/>앞뒤 판정 비교"]
    G["목록 · 상세 · 일정<br/>교환학생 모집: 미해당"]
    K["받은 알림<br/>판정 바뀜"]
    A --> B --> C --> D --> E
    E --> G
    E --> K
```

교환학생 모집은 평점 2.8 이상이 조건입니다. 2.7로 저장하면 서버를 다시 읽지 않고, 이미 읽은 공지를 새 조건으로 다시 판정합니다([compareVerdicts](lib/viewmodels/notice_view_model.dart#L280-L296)). 그래서 여러 화면의 배지가 같이 바뀝니다.

### 화면 5개 흐름

| 화면 | 할 수 있는 일 | 쓰는 데이터 | 파일 |
|---|---|---|---|
| 1 공지 | 전체 · 연세대 · GLC · 내 전공으로 나누기, 지원 가능 · 확인 필요 · 안내만 골라 보기, 마감순 · 최신순으로 보기, 분류로 거르기, 새 공지 배너 | GET /notices · /details · /conditions · /profile | [notice_list_screen.dart](lib/screens/notice_list_screen.dart) |
| 2 상세 | 판정과 이유, 핵심 내용, 조건 체크, 원문 근거, 원문 열기, 지원 예정에 담기 | POST /plans, DELETE /plans/{id} | [notice_detail_screen.dart](lib/screens/notice_detail_screen.dart) |
| 3 내 조건 | 전공 · 학기 · 평점 · 학점 · TOEFL · 국적 고치기, 저장하면 다시 판정 | GET /profile · /majors, PATCH /profile | [profile_form_screen.dart](lib/screens/profile_form_screen.dart) |
| 4 일정 | 한 달 달력에서 마감과 일정 보기, 책갈피에서 담은 공지 모아 보기 | GET /plans, DELETE /plans/{id} | [schedule_screen.dart](lib/screens/schedule_screen.dart) · [plans_screen.dart](lib/screens/plans_screen.dart) |
| 5 받은 알림 | 마감 7일 이내인 담은 공지, 새 공지, 판정이 바뀐 공지 보기 | GET /plans, 받은 알림은 앱 메모리 | [alerts_screen.dart](lib/screens/alerts_screen.dart) |

공지 → 상세, 공지의 종 → 받은 알림, 일정의 책갈피 → 지원 예정으로 이어집니다. 알림 설정(PATCH /settings)과 시연 도구는 [설정 탭](lib/screens/settings_screen.dart)에 있습니다.

<table>
  <tr>
    <td align="center" width="50%"><img src="docs/screenshots/app/profile.png" alt="내 조건: 전공만 필수이고 칸마다 그 조건을 보는 공지 수가 보인다" width="240"><br><sub>내 조건: 전공만 필수</sub></td>
    <td align="center" width="50%"><img src="docs/screenshots/app/alerts.png" alt="받은 알림: 마감 5일 전인 담은 공지와 새 공지" width="240"><br><sub>받은 알림: 놓친 것만 모아 보기</sub></td>
  </tr>
</table>

### 설계 결정: 모르면 "미해당"이 아니라 "확인 필요"

- **주장.** 비워 둔 칸이나 앱이 비교할 수 없는 조건은 "미해당"이 아니라 "확인 필요"로 보여 줍니다.
- **근거.** 이 앱이 막으려는 일은 지원할 수 있었던 공지를 놓치는 것입니다. 모르는 것을 "미해당"이라고 하면 그 공지를 열어 보지 않고, 놓친 줄도 모릅니다. "확인 필요"는 원문을 한 번 더 여는 것으로 끝납니다.
- **반론.** "확인 필요"가 많으면 결국 원문을 열어야 해서 배지가 쓸모없습니다. 위 캡처에서도 78건 중 지원 가능은 6건, 확인 필요는 26건입니다.
- **재반론.** 아는 척해서 줄이면 틀린 답이 늘어납니다. 그 대신 무엇을 확인할지 적습니다("확인 1개 · TOEFL 비움"). 내 조건의 칸마다 그 조건을 보는 공지 수도 보여 줘서, 어느 칸을 채우면 좋은지 고를 수 있습니다. 답이 확실한 것만 보고 싶으면 "지원 가능" 칩을 누르면 됩니다([묶는 규칙](lib/logic/groups.dart)).

### 왜 움직이나

대표 움직임은 **판정 배지 뒤집기**입니다. 나머지는 보조입니다.

| 움직임 | 왜 움직이나 | 움직임 줄이기면 |
|---|---|---|
| [판정이 바뀐 배지가 한 번 뒤집힘](lib/widgets/flip_verdict_pill.dart) | 내 조건을 고친 뒤 무엇이 바뀌었는지 눈이 바로 가게 합니다. 목록 맨 위 "방금 바뀐 공지"에서 뒤집힙니다 | 뒤집지 않고 바로 바뀜 |
| [새 공지 배너가 위에서 내려옴](lib/widgets/new_notice_banner.dart#L18-L20) | 방금 도착했다는 걸 알립니다 | 배너 없이 목록 첫 카드에 바로 보임 |
| [배너가 목록 첫 카드로 합쳐짐](lib/widgets/new_notice_banner.dart#L194-L195) | 방금 온 공지가 목록의 어디에 있는지 눈으로 따라가게 합니다 | 위와 같음 |
| [시작 화면의 "?"가 체크로 바뀜](lib/screens/start_screen.dart) | 최신 공지를 다 확인했다는 결과를 알립니다. 확인하지 못했으면 체크로 바꾸지 않습니다 | 기울거나 뒤집히지 않고 글자만 바뀜 |
| [상세가 오른쪽에서 밀려 들어옴](lib/widgets/motion.dart#L13-L17) | 한 단계 들어왔다는 것과 되돌아갈 방향을 알립니다 | 바로 바뀜 |

모두 [`reduceMotion()`](lib/widgets/motion.dart#L7-L11) 하나를 따릅니다. 기기의 '동작 줄이기'나 설정 탭의 "움직임 줄이기"가 켜져 있으면 참입니다.

---

## 5. 검증과 고찰

### 자동 테스트

2026.12.23에 실제로 돌린 결과입니다.

| 검사 | 결과 |
|---|---|
| 앱 테스트 (`tool/test_chrome.ps1`) | 파일 24개, **241개 모두 통과** |
| 공지 수집 · 자료 만들기 테스트 (`node --test`) | **8개 모두 통과** |
| `flutter analyze` | 0 issue |
| `flutter build web` | 성공 |

- 평점 2.7은 미해당, 2.8은 지원 가능처럼 [경계값](test/judge_test.dart#L117-L122)을 고정했습니다.
- 전공만 넣고 나머지를 모두 비워도, 비운 칸 때문에 미해당이 되는 공지는 [0건](test/judge_test.dart#L198-L208)입니다.
- 실제 공지 78건이 판정별로 몇 건씩 나뉘는지 [두 전공으로](test/groups_test.dart#L43-L63) 고정했습니다. 응용정보공학은 지원 가능 6건, 국제통상은 5건입니다(12/23 기준).
- 누구나 볼 수 있는 공지 자료(`feed.json`)에 내 조건이 들어가지 않는지 [배포할 때마다](.github/workflows/pages.yml) 확인합니다.

**원문 대조.** 지원 가능으로 나온 4건(교환학생, 캠퍼스내 복수전공, AI융합심화전공, 핸쏘꿈 장학생)을 제출 전에 원문과 다시 대조했고, 교환학생의 JLPT 대체 조건이 빠진 것을 찾아 고쳤습니다. 지금은 TOEFL 점수가 모자라도 [미해당이 아니라 확인 필요](test/judge_test.dart#L217-L222)로 보여 줍니다.

### 4상태

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/screenshots/app/state-loading.png" alt="로딩 화면" width="180"><br><sub>로딩</sub></td>
    <td align="center" width="25%"><img src="docs/screenshots/app/state-error.png" alt="오류 화면과 다시 시도 버튼" width="180"><br><sub>오류 · 다시 시도</sub></td>
    <td align="center" width="25%"><img src="docs/screenshots/app/state-empty.png" alt="빈 목록 화면" width="180"><br><sub>빈 목록</sub></td>
    <td align="center" width="25%"><img src="docs/screenshots/app/list.png" alt="데이터가 있는 목록 화면" width="180"><br><sub>데이터</sub></td>
  </tr>
</table>

설정 탭의 "시연 도구"에서 네 상태를 직접 볼 수 있습니다.

### 아이폰 실기기에서 찾아 고친 것

아이폰에 설치해 직접 써 보고 찾았습니다.

| 불편했던 것 | 고친 것 | 커밋 |
|---|---|---|
| 상세가 가운데에서 튀어나오는 것 같음 | 오른쪽에서 밀려 들어오고, 왼쪽 끝을 밀면 뒤로 | [689cb02](https://github.com/roykim1203/nadodwae-app/commit/689cb02) |
| 숫자 키패드를 닫을 수 없음, 설정을 찾기 어려움 | 키보드 위 "확인" 막대, 설정 탭 | [d78d042](https://github.com/roykim1203/nadodwae-app/commit/d78d042) |
| 앱 안에서 공지 내용을 볼 수 없음 | 핵심 내용 2~3줄과 "원문 열기" | [7e6f380](https://github.com/roykim1203/nadodwae-app/commit/7e6f380) · [e56eaa3](https://github.com/roykim1203/nadodwae-app/commit/e56eaa3) |
| 앱을 꺼 두면 알림이 오지 않음 | 마감 알림을 휴대폰에 미리 예약 | [a7c1367](https://github.com/roykim1203/nadodwae-app/commit/a7c1367) |
| 새 공지를 보려면 앱을 다시 설치해야 함 | 켤 때마다 최신 공지를 받아 옴 | [d1e28b5](https://github.com/roykim1203/nadodwae-app/commit/d1e28b5) |
| 담은 공지가 달력 맨 아래에 있어 찾기 어려움 | 일정 오른쪽 위 책갈피 | [c33e3ec](https://github.com/roykim1203/nadodwae-app/commit/c33e3ec) |
| 배너가 사라지면 새 공지가 어디 있는지 모름 | 배너가 목록 첫 카드로 합쳐짐 | [58fa4e5](https://github.com/roykim1203/nadodwae-app/commit/58fa4e5) |
| 안 되는 공지를 숨겨도 안내가 섞여 보기 불편함 (사용자 A도 같은 말을 함) | "지원 가능"만 보는 칩, 판정별 묶음 | [58cd39b](https://github.com/roykim1203/nadodwae-app/commit/58cd39b) |

12/23에 아이폰에서 확인했습니다. 앱을 끈 채 설정의 시험 알림(10초 뒤)이 잠금 화면에 오는 것을 보았고, 책갈피와 배너가 목록으로 합쳐지는 움직임도 확인했습니다. 실제 마감일에 오는 알림은 아직 그 날짜가 되지 않아 자동 테스트로만 확인했습니다.

### 다크패턴 예시와 정직한 버전

내 조건 화면 아래에 학습용 예시를 하나 두었습니다. 유형은 **미리 체크된 선택**입니다. 실제로 보내는 곳은 없습니다([코드](lib/widgets/dark_pattern_demo.dart)).

<table>
  <tr>
    <td align="center" width="50%"><img src="docs/screenshots/app/dark-pattern.png" alt="다크패턴 예시: 제공 동의가 미리 체크돼 있다" width="240"><br><sub>다크패턴 예시</sub></td>
    <td align="center" width="50%"><img src="docs/screenshots/app/dark-pattern-honest.png" alt="정직한 버전: 질문으로 묻고 체크가 비어 있다" width="240"><br><sub>정직한 버전</sub></td>
  </tr>
</table>

| | 다크패턴 예시 | 정직한 버전 |
|---|---|---|
| 처음 상태 | 체크돼 있음 | 비어 있음 |
| 문장 | "…제공에 동의합니다 (선택)", 작은 회색 글씨 | "내 조건을 제휴 장학재단에 보낼까요?" |
| 고르지 않으면 | 동의한 줄 모르고 넘어감 | "보내지 않아도 판정은 똑같아요"라고 알림 |

### 사용자 리뷰

| 누가 | 무엇을 해 봤나 | 어디서 막혔나 | 반영 / 보류 / 안 함과 이유 |
|---|---|---|---|
| 나 (만든 사람) | 아이폰에 설치해 공지 보기 · 내 조건 적기 · 마감 보기 | 숫자 키패드를 닫을 수 없음, 앱 안에서 공지 내용을 볼 수 없음, 앱을 꺼 두면 알림이 오지 않음 | **반영:** 위 표의 여덟 가지. **안 함:** 꺼진 앱에 새 공지를 바로 알리는 푸시 (서버와 유료 개발자 계정이 필요함) |
| 사용자 A (국제통상 전공) | 웹 데모에 내 조건을 넣고, 공지 5개의 지원 가능 여부를 1분 안에 확인하기. 4개 정도 알 수 있었음 | 대체로 쉬웠지만, 안 되는 공지를 숨겨도 안내와 확인 필요가 섞여 나옴 | **반영:** "지원 가능"만 보는 칸을 만들고 판정별로 묶음 ([58cd39b](https://github.com/roykim1203/nadodwae-app/commit/58cd39b)). 원하는 답을 바로 보게 하려는 앱의 목적과 맞아서 |
| 사용자 B (바이오생활공학 전공) | 웹 데모에 내 조건을 넣고, 공지 5개의 지원 가능 여부를 1분 안에 확인하기. 4개 정도 알 수 있었음 | 막힌 곳은 없음. 최근 공지와 마감이 가까운 공지가 맨 위에 있으면 좋겠다고 함 | **반영:** 마감이 가까운 순서를 기본으로 두고, 최신순으로도 볼 수 있게 정렬 버튼을 넣음 ([b9d02a8](https://github.com/roykim1203/nadodwae-app/commit/b9d02a8)). 두 순서를 한 목록에 섞으면 무엇이 급한지 알기 어려워져서 하나를 고르게 함 |

### 알려진 한계

- **새 공지는 사람이 저장한 만큼만 들어옵니다.** 학교 사이트가 프로그램 접속을 막아서, 브라우저로 저장한 목록 파일만 읽습니다. 막은 것을 우회하지 않습니다.
- **조건은 공지 80건 중 39건만 정리했습니다.** 정리하지 않은 공지는 조건을 맞춰 볼 수 없어서 원문을 열어야 합니다.
- **꺼진 앱에는 새 공지를 바로 알리지 못합니다.** 꺼 두어도 오게 만든 것은 미리 예약한 마감 알림뿐입니다.
- **아이폰은 데모 모드입니다.** 서버 없이 쓰고, 내 조건은 그 휴대폰에만 저장합니다.
- **판정은 참고용입니다.** 신청하기 전에 꼭 원문을 확인하세요.

---

## 6. 실행 방법

준비물: Flutter 3.47.8, Node.js 24, Chrome. 테스트 스크립트에는 PowerShell 7(`pwsh`)이 필요합니다. 다른 버전에서는 확인하지 않았습니다.

**1) 설치**

```bash
git clone https://github.com/roykim1203/nadodwae-app.git
cd nadodwae-app
flutter pub get
cd server
npm install
```

**2) 서버 켜기** (터미널 A, `server` 폴더)

```bash
npm run mock
```

http://localhost:3000/notices 에서 공지가 보이면 됩니다. 앱에서 바꾼 값은 `server/db.json`에 저장되고, `npm run reset`으로 처음 상태로 돌립니다.

**3) 앱 실행** (터미널 B, 저장소 폴더)

```bash
flutter run -d chrome
```

**4) 검사** (저장소 폴더)

```bash
flutter analyze
pwsh -File tool/test_chrome.ps1
flutter build web
node --test tool/make_feed.test.js server/collect.test.js
```

`tool/test_chrome.ps1`은 `flutter test`를 Chrome으로 돌리는 Windows용 스크립트입니다. 만든 PC에서는 Windows 스마트 앱 컨트롤이 `flutter test`의 실행 파일을 막아서, 보안 설정을 끄지 않고 이렇게 돌립니다.

**5) 데모 모드** (서버 없이)

```bash
flutter run -d chrome --dart-define=DEMO=true
```

웹에서는 새로고침하면 처음 값으로 돌아갑니다. main에 push하면 데모 사이트가 새로 올라갑니다.

**6) 아이폰 실기기** (맥에서)

`ios/Runner.xcworkspace`를 Xcode로 열어 Signing & Capabilities에서 내 팀을 고른 뒤, 아이폰을 연결하고 실행합니다. iOS 15 이상이 필요합니다.

```bash
flutter run --release --dart-define=DEMO=true
```

**서버 주소** (정하는 곳은 [lib/config.dart](lib/config.dart) 한 곳)

| 실행 대상 | 서버 주소 | 바꾸는 법 |
|---|---|---|
| Chrome · macOS · iOS 시뮬레이터 | `http://localhost:3000` | 기본값 |
| Android 에뮬레이터 | `http://10.0.2.2:3000` | 기본값 (자동) |
| 실기기 (같은 Wi-Fi) | `http://<PC IP>:3000` | `--dart-define=API_BASE=http://<PC IP>:3000` |
| 데모 모드 | 없음 (최신 공지는 `feed.json`) | `--dart-define=DEMO=true` |

직접 써 본 것은 Chrome과 아이폰 데모 모드입니다. 나머지 주소는 코드에 있는 기본값입니다.

---

## 7. 참고 자료와 AI 사용 기록

### 공식 문서

- Flutter: [문서](https://docs.flutter.dev) · [FutureBuilder](https://api.flutter.dev/flutter/widgets/FutureBuilder-class.html) · [Form 검증](https://docs.flutter.dev/cookbook/forms/validation) · [상태 관리](https://docs.flutter.dev/data-and-backend/state-mgmt/simple) · [MethodChannel](https://docs.flutter.dev/platform-integration/platform-channels) · [동작 줄이기](https://api.flutter.dev/flutter/widgets/MediaQueryData/disableAnimations.html)
- Dart: [async/await](https://dart.dev/libraries/async/async-await)
- 패키지와 서버: [provider](https://pub.dev/packages/provider) · [http](https://pub.dev/packages/http) · [json-server 0.17.4](https://github.com/typicode/json-server/tree/v0.17.4)

### 시작 템플릿

[hongsw/gai3008-final-starter](https://github.com/hongsw/gai3008-final-starter)를 복사해 시작했습니다. 화면 → ViewModel → Repository 3층 구조와 4상태 화면 조각을 이어받았고, 도메인 · 데이터 · 화면은 내 앱에 맞게 새로 만들었습니다. `docs/guide` · `docs/prompts` · `docs/learn` · `i18n`은 템플릿에 들어 있던 교육자료입니다(ⓒ 2026 Baryon Labs · 연세대학교 GAI3008-01).

내가 쓴 계획과 기록: [goal.md](docs/goal.md) · [menu.md](docs/menu.md) · [design.md](docs/design.md) · [progress.md](docs/progress.md) · [evidence.md](docs/evidence.md)

### 공지 데이터

- 앱에 든 공지 80건은 모두 실제 공지입니다: 연세대 공식 30건 · GLC 20건 · 전공 홈페이지 30건(응용정보공학 11 · 문화미디어 9 · 바이오생활공학 7 · 국제통상 3).
- 게시판 전체가 아니라 최근 공지만 넣었습니다. 그보다 지난 공지는 이미 마감이라 뺐습니다.
  - 연세대: 최근 글 30건 (12/4~12/22)
  - GLC: 최근 30일 20건 (11/23~12/18)
  - 전공 홈페이지: 글이 드물어서 올해 3월 것까지 30건
- 핵심 내용 · 일정 · 지원 조건은 AI가 공지 원문을 읽고 정리했습니다. 조건을 정리한 공지는 39건입니다.
- 새 공지는 사람이 브라우저로 저장한 목록 파일에서 모읍니다. 저장할 주소와 이름은 [server/README.md](server/README.md)에 있습니다.
- 아이폰 앱과 데모 사이트는 켤 때마다 GitHub Pages의 `feed.json`을 읽습니다. 이 파일에는 공지 자료만 있고 내 조건은 없습니다.

### 디자인 참고와 글꼴

- 학생 개인 프로젝트 · 학교 공식 앱이 아니에요
- 디자인 참고: 응용정보공학전공 홈페이지 · 글꼴: Paperlogy (SIL OFL 1.1)
- 글꼴 출처: [github.com/Freesentation/paperlogy](https://github.com/Freesentation/paperlogy)
- 글꼴 라이선스 전문: [assets/fonts/OFL.txt](assets/fonts/OFL.txt)

### AI 사용 기록

커밋마다 마지막 줄에 무엇을 받아들이고, 고치고, 버렸는지 적었습니다. 그중에서 골랐습니다.

**채팅 Claude** (기획 · 디자인 · 공지 원문 정리)

| | 무엇을 | 커밋 |
|---|---|---|
| 받아들임 | 공지 원문을 읽고 줄인 핵심 내용 · 일정 · 조건 | [7e6f380](https://github.com/roykim1203/nadodwae-app/commit/7e6f380) |
| 받아들임 | 달력 세부 설계 (마감일만, 점 색, 스위치 2개, 다가오는 마감) | [a36a275](https://github.com/roykim1203/nadodwae-app/commit/a36a275) |
| 고침 | 시안의 알림 탭이 종과 겹쳐서 뺌. 내 조건이 전부 필수처럼 보여서 전공 말고는 비워도 되게 함 | [1af7ca3](https://github.com/roykim1203/nadodwae-app/commit/1af7ca3) |
| 고침 | 응용정보공학 말고 다른 전공 홈페이지 네 곳도 보게 함 | [8f88cc9](https://github.com/roykim1203/nadodwae-app/commit/8f88cc9) |
| 버림 | 브라우저인 척 학교 사이트에 접속하기, 분류가 없는 RSS | [7733184](https://github.com/roykim1203/nadodwae-app/commit/7733184) |
| 버림 | 전공 홈페이지의 연회색 날짜 색(대비 2.1:1이라 읽기 어려움), 캠퍼스 사진과 학교 로고 | [f2d3d15](https://github.com/roykim1203/nadodwae-app/commit/f2d3d15) |

**Claude Code** (코드)

| | 무엇을 | 커밋 |
|---|---|---|
| 받아들임 | 학교 사이트의 차단을 우회하지 않는다는 판단 | [7733184](https://github.com/roykim1203/nadodwae-app/commit/7733184) |
| 받아들임 | 보안 설정을 바꾸지 않고 Chrome으로 테스트하는 스크립트 | [4f42c5c](https://github.com/roykim1203/nadodwae-app/commit/4f42c5c) |
| 고침 | 칩 글자를 시안대로 바꾸고, Claude Code가 정한 값을 design.md에 적어 문서와 코드를 맞춤 | [d111f21](https://github.com/roykim1203/nadodwae-app/commit/d111f21) |
| 고침 | 띠 문구를 Claude Code가 정한 것에서 시안 문구로 | [78eb7fb](https://github.com/roykim1203/nadodwae-app/commit/78eb7fb) |
| 버림 | 주 색 하나로 나머지 색을 자동으로 만드는 방식 (디자인 규칙에 없는 색이 생김) | [d111f21](https://github.com/roykim1203/nadodwae-app/commit/d111f21) |
| 버림 | 앱 파일을 읽는 테스트 1개 (Chrome 테스트에서는 읽을 수 없음) | [ffeff0c](https://github.com/roykim1203/nadodwae-app/commit/ffeff0c) |

앱 안의 "AI 조건 후보"는 실시간 AI가 아닙니다. 준비한 예시 답변을 5초 로딩 뒤에 보여 주고, 화면에 그렇게 표시합니다. 판정에는 쓰지 않습니다.
