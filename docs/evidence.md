# evidence.md — 발표에서 말할 근거

> 작업을 마칠 때마다 한 줄씩 더한다. 실명 · 학번은 적지 않는다.

| 날짜 | 근거 | 볼 곳 |
|---|---|---|
| 12/22 | 시안을 사용자 입장에서 다시 보고 메뉴 중복과 '다 필수처럼 보이는 입력'을 찾아 구조를 고침(탭 4→3, 비운 칸 = 확인 필요) | docs/goal.md 4절, docs/menu.md |
| 12/22 | 학교 사이트가 프로그램 접속을 막는 걸 확인하고, 우회하지 않고 사람이 저장한 목록 페이지를 읽는 방식으로 바꿈 | docs/goal.md 5절, docs/menu.md |
| 12/23 | 판정 규칙을 순수 함수 한 곳에 두고 테스트로 고정함: 평점 2.7은 미해당 · 2.8은 지원 가능(경계값), 전공만 넣고 나머지를 모두 비워도 미해당 0건 | lib/logic/judge.dart, test/judge_test.dart |
| 12/23 | 내 조건을 저장하면 전후 판정을 비교해 바뀐 배지만 한 번 뒤집음(왜 움직이나: 무엇이 바뀌었는지 눈이 바로 가게). 평점 3.2 → 2.7이면 2264 하나만 바뀌는 것을 테스트로 고정 | lib/widgets/flip_verdict_pill.dart, test/verdict_flip_test.dart |
| 12/23 | 저장해 둔 실제 목록 페이지에서 새 공지 14건을 수집하자 켜 둔 앱에 배너가 뜸. 교원 채용 2건과 다른 전공 1건은 빼고 11건만 알림(내게 필요 없는 알림을 줄임) | lib/logic/alerts.dart, lib/viewmodels/alert_view_model.dart, test/alerts_test.dart |
| 12/23 | 실기기에서 직접 써 보고 고침: 가운데에서 튀어나오던 화면 전환 → 오른쪽에서 밀려 들어오고 밀어서 뒤로, 확인 키가 없는 아이폰 숫자 키패드 → 키보드 위 "확인" 막대, 시트 안에 숨어 있던 설정 → 설정 탭 한 화면, 세 게시판을 따로 찾아보던 공지 → 한 목록에서 연세대 · GLC · 내 전공으로 나눠 보기, 목록으로만 보던 마감 → 한 달 달력, 빈 흰 화면으로 켜지던 앱 → "나도 돼?" 시작 화면, 앱에서 볼 수 없던 공지 내용 → 핵심 내용과 원문 열기, 안내에도 붙던 "조건 미정리" → "안내"로 구분하고 달력에 일정으로, 앱을 꺼 두면 오지 않던 알림 → 휴대폰에 예약한 마감 알림(12/23 아이폰에서 앱을 끈 채 시험 알림이 잠금 화면에 오는 것을 확인. 실제 마감일 알림은 날짜가 되지 않아 자동 테스트로만 확인) | lib/widgets/motion.dart, lib/widgets/number_pad_bar.dart, lib/screens/settings_screen.dart, lib/logic/scope.dart, lib/logic/calendar.dart, lib/screens/start_screen.dart, lib/screens/notice_detail_screen.dart, lib/logic/reminders.dart |
| 12/23 | 다시 설치해야 보이던 새 공지 → 켤 때마다 최신 공지를 받아 바로 보임. 확인하지 못했으면 시작 화면의 "?"를 체크로 바꾸지 않고 "인터넷이 없어 저장된 공지를 보여 줘요"라고 알림(확인하지 못했는데 확인했다고 하지 않게). 누구나 볼 수 있는 자료라 내 조건이 들어가지 않는지 배포할 때마다 테스트로 확인 | tool/make_feed.js, tool/make_feed.test.js, lib/screens/start_screen.dart, test/feed_test.dart |
| 12/23 | 실기기에서 써 보고 찾은 "어디 갔지?" 세 가지를 고침: 배너가 닫히면 어디 있는지 모르던 새 공지 → 배너가 목록 첫 카드로 들어가고 읽을 때까지 맨 위에, 달력 맨 아래에 있던 지원 예정 → 오른쪽 위 책갈피, 판정할 것이 없는데 판정부터 보이던 안내 공지 → 핵심 내용부터. 움직임이 끝난 자리와 진짜 카드의 자리가 같은지(튀지 않는지)도 테스트로 고정 | lib/widgets/new_notice_banner.dart, lib/screens/notice_list_screen.dart, lib/screens/plans_screen.dart, lib/screens/notice_detail_screen.dart, test/new_notice_test.dart |
| 12/23 | 첫 사용자 후기를 받아 그날 고침: 사용자 A(국제통상 전공)가 공지 5개 중 4개 정도는 1분 안에 판정을 알았지만 "딱 지원 가능한 것만 보는 필터"를 원함 → 판정 칩과 묶음으로 바꿔 78건 중 지원 가능 5건만 바로 봄(국제통상, 견본 성적 기준). 묶음별 건수를 실제 공지로 테스트에 고정해, 한 공지가 두 묶음에 들어가거나 빠지지 않게 함 | README.md 5절, lib/logic/groups.dart, test/groups_test.dart |
| 12/23 | 두 번째 사용자 후기도 그날 반영: 사용자 B(바이오생활공학 전공)도 공지 5개 중 4개 정도는 1분 안에 판정을 알았고, 최근 공지와 마감이 가까운 공지를 맨 위에서 보고 싶어 함 → 두 순서를 한 목록에 섞으면 무엇이 급한지 알기 어려워서, 마감순을 기본으로 두고 최신순을 고르는 버튼을 넣음. 정렬을 바꿔도 빠지거나 더해지는 공지가 없는지 실제 공지로 테스트 | README.md 5절, lib/logic/groups.dart, test/groups_test.dart |
| 12/23 | 제출 전에 "지원 가능"으로 나온 4건을 원문과 다시 대조해, AI가 정리하면서 빠뜨린 조건을 찾음: 교환학생 모집은 TOEFL 79점 대신 JLPT로도 지원할 수 있는데, TOEFL이 모자라면 "미해당"으로 나왔음 → "모르면 미해당이라고 하지 않는다"는 원칙대로 "확인 필요"로 고치고 테스트로 고정 | README.md 5절, lib/logic/judge.dart, test/judge_test.dart |
