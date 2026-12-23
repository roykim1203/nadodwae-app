// 공지 나누기 테스트 — 전체 · 연세대 · GLC · 내 전공, 전공 배정 전과 공지가 없는 전공의 안내.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/logic/scope.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/screens/profile_form_screen.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 연세대 · GLC · 전공 홈페이지 공지가 섞인 5건
final _mixed = [
  for (final id in [1945086, 100506, 2261, 2252, 2263]) demoNotice(id),
];

Set<int> _idsIn(NoticeScope scope, String major) => {
  for (final n in demoNotices)
    if (inScope(scope, n, demoConditions, major)) n.id,
};

List<int> _shown(WidgetTester tester) => [
  for (final c in tester.widgetList<NoticeCard>(find.byType(NoticeCard)))
    c.notice.id,
];

Future<void> _pick(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(SegmentedButton<NoticeScope>),
      matching: findText(label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('규칙: 올라온 곳으로 나누고, 내 전공에는 그 전공만 지원할 수 있는 공지도 넣는다', () {
    expect(_idsIn(NoticeScope.all, ''), hasLength(80));
    expect(_idsIn(NoticeScope.yonsei, ''), hasLength(30));
    expect(_idsIn(NoticeScope.glc, ''), hasLength(20));

    final mine = _idsIn(NoticeScope.major, '응용정보공학');
    expect(mine, hasLength(12)); // 전공 홈페이지 11건 + AI융합심화전공
    expect(mine, contains(2261));
    // 문화미디어 홈페이지 공지는 전공 이름(majors)이 비어 있어도 올라온 곳으로 찾는다
    expect(
      _idsIn(NoticeScope.major, '문화미디어'),
      allOf(hasLength(greaterThanOrEqualTo(9)), contains(2486502)),
    );
    expect(_idsIn(NoticeScope.major, '바이오생활공학'), containsAll([2252, 3487952]));
    expect(_idsIn(NoticeScope.major, '한국언어문화교육'), isEmpty);
    expect(_idsIn(NoticeScope.major, ''), isEmpty); // 배정 전
  });

  testWidgets('네 칸을 누르면 그곳의 공지만 보이고, 카드에 출처가 보인다', (tester) async {
    await pumpSeedApp(tester, notices: _mixed);
    // 채용 2263은 숨긴다. 지원 가능(마감 가까운 순) 다음에 안 되는 공지(최신순)
    expect(_shown(tester), [2261, 1945086, 100506, 2252]);
    expect(find.widgetWithText(NoticePill, '연세대'), findsOneWidget);
    expect(find.widgetWithText(NoticePill, 'GLC'), findsNWidgets(2));
    expect(find.widgetWithText(NoticePill, '응용정보공학'), findsOneWidget);

    await _pick(tester, '연세대');
    expect(_shown(tester), [1945086]);
    expect(findTextContaining('교원 채용 공고'), findsNothing); // GLC에만 있다

    await _pick(tester, 'GLC');
    expect(_shown(tester), [2261, 2252]);

    await _pick(tester, '내 전공');
    expect(_shown(tester), [2261, 100506]); // 끝난 행사가 뒤로
    expect(find.byType(ChoiceChip), findsNWidgets(4)); // 판정 칩도 똑같이 쓴다
    await tester.tap(groupChip('지원 가능 1'));
    await tester.pumpAndSettle();
    expect(_shown(tester), [2261]);
    expect(findTextContaining('최근 공지가 없어요'), findsNothing);
  });

  testWidgets('공지가 하나도 없는 전공: 목록 대신 까닭을 알린다', (tester) async {
    await pumpSeedApp(
      tester,
      notices: _mixed,
      profile: const Profile(major: '한국언어문화교육'),
    );
    await _pick(tester, '내 전공');
    expect(
      findText(
        '이 전공 홈페이지에는 최근 공지가 없어요. '
        'GLC 공지에서 전공 공지가 올라오면 여기에 보여 줘요.',
      ),
      findsOneWidget,
    );
    expect(_shown(tester), isEmpty);
  });

  testWidgets('전공 배정 전: 안내와 내 조건으로 가는 버튼이 보인다', (tester) async {
    await pumpSeedApp(
      tester,
      notices: _mixed,
      profile: const Profile(major: ''),
    );
    await _pick(tester, '내 전공');
    expect(findText('내 조건에서 전공을 고르면 전공 공지를 보여 줘요'), findsOneWidget);
    expect(_shown(tester), isEmpty);
    await tester.tap(findText('내 조건에서 전공 고르기'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileFormScreen), findsOneWidget);
  });

  testWidgets('폭 360에서도 네 칸과 판정 칩 4개가 각각 한 줄에 들어간다', (tester) async {
    // 건수가 두 자리인 실제 데이터로 본다
    await pumpSeedApp(tester, notices: demoNotices, width: 360, folded: true);
    final chips = find.byType(ChoiceChip);
    expect(chips, findsNWidgets(4));
    expect(tester.getSize(chips.first).height, greaterThanOrEqualTo(44));
    // 글자가 두 줄이 되면 칸이 높아진다
    expect(
      tester.getSize(find.byType(SegmentedButton<NoticeScope>)).height,
      48,
    );
    // 테스트 글꼴은 글자마다 정사각형이라 실제(글자 크기의 약 0.66배)보다 넓다.
    // 실제보다 조금 넓은 0.75배로 줄여서 한 줄에 들어가는지 본다
    tester.platformDispatcher.textScaleFactorTestValue = 0.75;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect({
      for (var i = 0; i < 4; i++) tester.getTopLeft(chips.at(i)).dy,
    }, hasLength(1));
  });
}
