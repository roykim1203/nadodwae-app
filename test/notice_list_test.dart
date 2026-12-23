// 목록 화면 테스트 — 4상태 · 최신순 · 분류 칩 · 판정 배지 · 숨기기. 가짜 Repository를 넣어 서버 없이 돈다.
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/screens/profile_form_screen.dart';
import 'package:final_starter/viewmodels/notice_view_model.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:final_starter/widgets/verdict_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 분류가 섞인 공지 (지어낸 값). 일부러 날짜순이 아니게 둔다
const _mixed = [
  Notice(id: 1, title: '견본 장학', category: '장학', date: '2026-12-10'),
  Notice(id: 2, title: '견본 채용', category: '채용', date: '2026-12-16'),
  Notice(
    id: 3,
    title: '견본 전공 실험',
    category: '학사',
    date: '2026-12-15',
    majors: '바이오생활공학',
  ),
];

/// 카드 한 장(공지 번호)에 이 글자가 보이는지
Finder _inCard(int id, String text) => find.descendant(
  of: find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == id),
  matching: findText(text),
);

Finder _chip(String label) => find.widgetWithText(ChoiceChip, label);

/// 지금 보이는 카드의 제목을 위에서부터
List<String> _titles(WidgetTester tester) => [
  for (final c in tester.widgetList<NoticeCard>(find.byType(NoticeCard)))
    c.notice.title,
];

void main() {
  test('최신 날짜순: 같은 날은 번호가 큰 것부터, 날짜 없는 공지는 맨 아래', () async {
    final vm = NoticeViewModel(
      FakeNoticeRepository(
        seed: const [
          Notice(id: 5),
          Notice(id: 10, date: '2026-12-15'),
          Notice(id: 12, date: '2026-12-15'),
          Notice(id: 11, date: '2026-12-18'),
        ],
      ),
    );
    final notices = await vm.noticesFuture;
    expect(notices.map((n) => n.id), [11, 12, 10, 5]);
  });

  testWidgets('데이터 상태: 최신 공지가 위에 있고, 카드를 누르면 상세가 열린다', (tester) async {
    longScreen(tester); // 아래 탭 막대에 카드가 가리지 않게
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: sampleNotices)),
    );
    await tester.pumpAndSettle();

    expect(findText('나도돼'), findsOneWidget);
    expect(_titles(tester), ['견본 학사 공지', '견본 장학 공지']);

    await tester.tap(findText('견본 장학 공지'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeCard), findsNothing); // 상세 화면으로 넘어왔다
    expect(findText('견본 장학 공지'), findsOneWidget);
  });

  testWidgets('분류 칩: 고른 분류만 보이고, 없는 분류는 안내가 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: _mixed)),
    );
    await tester.pumpAndSettle();
    expect(_chip('채용'), findsNothing); // 채용은 칩으로 두지 않는다

    await tester.tap(_chip('장학'));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['견본 장학']);
    expect(findTextContaining('교원 채용 공고'), findsNothing);

    await tester.tap(_chip('취업'));
    await tester.pumpAndSettle();
    expect(findText('지금 볼 수 있는 취업 공지가 없어요.'), findsOneWidget);

    await tester.tap(_chip('전체'));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['견본 장학', '견본 전공 실험']); // 다른 전공은 뒤로
  });

  testWidgets('교원 채용 공고: 처음엔 숨기고, 보기를 누르면 날짜순 자리에 보인다', (tester) async {
    longScreen(tester);
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: _mixed)),
    );
    await tester.pumpAndSettle();
    expect(findText('견본 채용'), findsNothing);
    expect(findText('교원 채용 공고 1건은 숨겼어요'), findsOneWidget);

    await tester.tap(findText('보기'));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['견본 채용', '견본 장학', '견본 전공 실험']);

    await tester.tap(findText('숨기기'));
    await tester.pumpAndSettle();
    expect(findText('견본 채용'), findsNothing);
  });

  testWidgets('카드: 전공 알약이 보이고, 화면 낭독기는 제목, 판정 순서로 읽는다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: _mixed)),
    );
    await tester.pumpAndSettle();

    expect(findText('바이오생활공학'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '견본 전공 실험, 다른 전공, 바이오생활공학 공지, GLC, 학사, 바이오생활공학, 2026.12.15',
      ),
      findsOneWidget,
    );
  });

  testWidgets('안내 공지 카드에는 이유 줄 없이 "안내" 배지만 있다', (tester) async {
    await pumpSeedApp(tester, notices: [demoNotice(1945058)]);
    expect(findText('안내'), findsOneWidget);
    expect(findTextContaining('신청 없이 확인하는 공지'), findsNothing);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: _mixed)),
    );
    await tester.pumpAndSettle(); // 넘치면 여기서 오류가 나 실패한다
    expect(_titles(tester), ['견본 장학', '견본 전공 실험']); // 다른 전공은 뒤로

    // 판정 배지 · D-day · 내 조건 카드가 모두 있는 화면도 같다
    await tester.pumpWidget(const SizedBox());
    await pumpSeedApp(tester, width: 360);
    expect(find.byType(VerdictPill), findsWidgets);
  });

  testWidgets('판정 배지: 카드마다 판정 · 이유 · 마감 D-day가 보인다', (tester) async {
    await pumpSeedApp(tester);

    expect(_inCard(2264, '지원 가능'), findsOneWidget);
    expect(_inCard(2264, '학기·평점·TOEFL 충족'), findsOneWidget);
    expect(_inCard(2264, '12/28 시작 · 마감 D-14'), findsOneWidget);
    expect(_inCard(2261, '내일 시작 · 마감 D-7'), findsOneWidget);
    expect(_inCard(2250, '확인 필요'), findsOneWidget);
    expect(_inCard(2265, '누구나'), findsOneWidget);
    // 마감 배지가 있으면 D-day 자리에 "마감"을 또 쓰지 않는다
    expect(_inCard(2253, '마감'), findsOneWidget);
    expect(findText('6건 · 지원 가능 3 · 확인 필요 1'), findsOneWidget);
  });

  testWidgets('안 되는 공지 숨기기: 켜면 빠지고, 맨 아래 보기를 누르면 돌아온다', (tester) async {
    // 전공 배정 전: 2258 · 2261은 미해당, 2253은 마감
    await pumpSeedApp(
      tester,
      profile: const Profile(major: '', semesters: 4, gpa: 3.2, korean: true),
    );
    List<int> ids() => [
      for (final c in tester.widgetList<NoticeCard>(find.byType(NoticeCard)))
        c.notice.id,
    ];
    expect(ids(), [2265, 2264, 2261, 2258, 2250, 2253]); // 끝난 2253은 맨 뒤
    expect(findTextContaining('안 되는 공지 3건'), findsNothing);

    await tester.tap(findText('안 되는 공지 숨기기'));
    await tester.pumpAndSettle();
    expect(ids(), [2265, 2264, 2250]); // 누구나 · 확인 필요는 남는다
    expect(findText('안 되는 공지 3건은 숨겼어요'), findsOneWidget);

    await tester.tap(findText('보기'));
    await tester.pumpAndSettle();
    expect(ids(), hasLength(6));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('다른 전공 공지는 더 최신이어도 볼 공지 뒤, 끝난 공지 앞에 있다', (tester) async {
    // 3487952: 바이오생활공학 공지(12/22)로 넷 중 가장 최신이다
    final notices = [
      for (final id in [3487952, 2265, 2250, 100506]) demoNotice(id),
    ];
    List<int> ids() => [
      for (final c in tester.widgetList<NoticeCard>(find.byType(NoticeCard)))
        c.notice.id,
    ];
    await pumpSeedApp(tester, notices: notices);
    expect(_inCard(3487952, '다른 전공'), findsOneWidget);
    expect(ids(), [2265, 2250, 3487952, 100506]);
    expect(findTextContaining('4건 ·'), findsOneWidget); // 건수는 그대로

    // 그 전공 학생에게는 날짜 순서 그대로 맨 앞이다
    await tester.pumpWidget(const SizedBox());
    await pumpSeedApp(
      tester,
      notices: notices,
      profile: const Profile(major: '바이오생활공학'),
    );
    expect(ids().first, 3487952);
  });

  testWidgets('끝난 공지는 "지난 공지" 제목 아래로 간다', (tester) async {
    // 2265(12/18)와 2261(12/15) 사이에 끼는 끝난 공지들
    final ids = [2265, 2253, 100506, 2250];
    await pumpSeedApp(tester, notices: [for (final id in ids) demoNotice(id)]);
    final heading = tester.getTopLeft(findText('지난 공지 2건')).dy;
    double top(int id) => tester
        .getTopLeft(
          find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == id),
        )
        .dy;
    expect(top(2265), lessThan(top(2250)));
    expect(top(2250), lessThan(heading));
    expect(heading, lessThan(top(100506)));
    expect(top(100506), lessThan(top(2253))); // 그 안에서는 최신순

    // 끝난 공지를 숨기면 제목도 없다
    await tester.tap(findText('안 되는 공지 숨기기'));
    await tester.pumpAndSettle();
    expect(findTextContaining('지난 공지'), findsNothing);
  });

  testWidgets('내 조건 카드: 어떤 조건으로 판정했는지 보인다', (tester) async {
    await pumpSeedApp(tester);
    expect(findText('내 조건 · 응용정보공학'), findsOneWidget);
    expect(findText('4학기 이수 · 평점 3.2 · TOEFL 90'), findsOneWidget);
    // 겹친 카드는 가려지지 않고 눌리고, 내 조건 탭으로 간다
    await tester.tap(findText('내 조건 · 응용정보공학'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileFormScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpSeedApp(tester, profile: const Profile(major: '', semesters: 4));
    expect(findText('내 조건 · 전공 배정 전'), findsOneWidget);
    expect(findText('4학기 이수 · 비운 칸 4개'), findsOneWidget);
  });

  testWidgets('목록을 아래로 당기면 다시 불러오고, 새로고침 아이콘은 없다', (tester) async {
    final repository = await pumpSeedApp(tester);
    tester.view.physicalSize = const Size(390, 844); // 당기는 거리는 화면 높이에 비례한다
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh), findsNothing);
    final before = repository.noticeFetches;
    await tester.fling(
      find.byType(NoticeCard).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(repository.noticeFetches, before + 1);
    expect(findText(demoFirstTitle), findsOneWidget);
  });

  testWidgets('배지는 판정 7종 모두 글자로 구분된다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [for (final v in Verdict.values) VerdictPill(v)],
        ),
      ),
    );
    for (final label in [
      '지원 가능', '확인 필요', '미해당', '누구나', '마감', '조건 미정리', '다른 전공', //
    ]) {
      expect(findText(label), findsOneWidget);
    }
  });

  testWidgets('빈 상태: 서버가 빈 배열을 주면 안내가 보인다', (tester) async {
    await tester.pumpWidget(AppRoot(repository: FakeNoticeRepository()));
    await tester.pumpAndSettle();

    expect(findText('아직 공지가 없습니다.'), findsOneWidget);
  });

  testWidgets('오류 상태: 실패하면 다시 시도 버튼이 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(fail: true)),
    );
    await tester.pumpAndSettle();

    expect(findText('정보를 불러오지 못했습니다.'), findsOneWidget);
    expect(findText('다시 시도'), findsOneWidget);
  });

  testWidgets('오류 상태: 내 조건만 실패해도 판정 없이 목록을 보여 주지 않는다', (tester) async {
    await tester.pumpWidget(
      AppRoot(
        repository: FakeNoticeRepository(
          seed: sampleNotices,
          failProfile: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoticeCard), findsNothing);
    expect(findText('다시 시도'), findsOneWidget);
  });

  testWidgets('데모 스위치 empty: 데이터가 있어도 빈 상태를 일부러 볼 수 있다', (tester) async {
    await tester.pumpWidget(
      AppRoot(
        repository: FakeNoticeRepository(seed: sampleNotices),
        demoState: DemoState.empty,
      ),
    );
    await tester.pumpAndSettle();

    expect(findText('아직 공지가 없습니다.'), findsOneWidget);
  });
}
