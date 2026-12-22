// 목록 화면 테스트 — 4상태 · 최신순 · 분류 칩 · 채용 숨김. 가짜 Repository를 넣어 서버 없이 돈다.
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/viewmodels/notice_view_model.dart';
import 'package:final_starter/widgets/notice_card.dart';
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
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: sampleNotices)),
    );
    await tester.pumpAndSettle();

    expect(find.text('나도돼'), findsOneWidget);
    expect(_titles(tester), ['견본 학사 공지', '견본 장학 공지']);

    await tester.tap(find.text('견본 장학 공지'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeCard), findsNothing); // 상세 화면으로 넘어왔다
    expect(find.text('견본 장학 공지'), findsOneWidget);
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
    expect(find.textContaining('교원 채용 공고'), findsNothing);

    await tester.tap(_chip('취업'));
    await tester.pumpAndSettle();
    expect(find.text('취업 공지가 없어요.'), findsOneWidget);

    await tester.tap(_chip('전체'));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['견본 전공 실험', '견본 장학']);
  });

  testWidgets('교원 채용 공고: 처음엔 숨기고, 보기를 누르면 날짜순 자리에 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: _mixed)),
    );
    await tester.pumpAndSettle();
    expect(find.text('견본 채용'), findsNothing);
    expect(find.text('교원 채용 공고 1건은 숨겼어요'), findsOneWidget);

    await tester.tap(find.text('보기'));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['견본 채용', '견본 전공 실험', '견본 장학']);

    // 카드가 늘어 버튼이 화면 아래로 밀렸으므로 스크롤한 뒤 누른다
    await tester.scrollUntilVisible(find.text('숨기기'), 100);
    await tester.pumpAndSettle();
    await tester.tap(find.text('숨기기'));
    await tester.pumpAndSettle();
    expect(find.text('견본 채용'), findsNothing);
  });

  testWidgets('카드: 전공 알약이 보이고, 화면 낭독기는 제목부터 읽는다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(seed: _mixed)),
    );
    await tester.pumpAndSettle();

    expect(find.text('바이오생활공학'), findsOneWidget);
    expect(
      find.bySemanticsLabel('견본 전공 실험, 학사, 바이오생활공학, 2026-12-15'),
      findsOneWidget,
    );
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
    expect(_titles(tester), ['견본 전공 실험', '견본 장학']);
  });

  testWidgets('빈 상태: 서버가 빈 배열을 주면 안내가 보인다', (tester) async {
    await tester.pumpWidget(AppRoot(repository: FakeNoticeRepository()));
    await tester.pumpAndSettle();

    expect(find.text('아직 공지가 없습니다.'), findsOneWidget);
  });

  testWidgets('오류 상태: 실패하면 다시 시도 버튼이 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeNoticeRepository(fail: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('정보를 불러오지 못했습니다.'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });

  testWidgets('데모 스위치 empty: 데이터가 있어도 빈 상태를 일부러 볼 수 있다', (tester) async {
    await tester.pumpWidget(
      AppRoot(
        repository: FakeNoticeRepository(seed: sampleNotices),
        demoState: DemoState.empty,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('아직 공지가 없습니다.'), findsOneWidget);
  });
}
