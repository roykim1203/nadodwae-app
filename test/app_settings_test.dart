// 다크패턴 예시(내 조건 화면, 1개)와 설정 탭 테스트.
import 'package:final_starter/screens/notice_list_screen.dart';
import 'package:final_starter/widgets/dark_pattern_demo.dart';
import 'package:final_starter/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _title = '다크패턴 예시 · 미리 체크된 선택';
const _notSent = '학습용 예시라서 실제로 보내는 곳은 없어요';
const _bad = '제휴 장학재단에 내 조건(학기·평점·어학) 제공에 동의합니다 (선택)';

bool? _checked(WidgetTester tester) =>
    tester.widget<Checkbox>(find.byType(Checkbox)).value;

void main() {
  testWidgets('다크패턴 예시: 처음엔 미리 체크, 정직한 버전은 체크 해제', (tester) async {
    await pumpSeedApp(tester);
    await openProfileForm(tester);
    expect(find.byType(DarkPatternDemo), findsOneWidget);
    expect(find.text(_title), findsOneWidget);
    expect(find.text(_notSent), findsOneWidget);
    expect(find.text(_bad), findsOneWidget);
    expect(_checked(tester), isTrue);

    await tester.tap(find.text('정직한 버전 보기'));
    await tester.pumpAndSettle();
    // 제목과 "보내는 곳은 없어요"는 어느 쪽에서나 보인다
    expect(find.text(_title), findsOneWidget);
    expect(find.text(_notSent), findsOneWidget);
    expect(find.text(_bad), findsNothing);
    expect(find.text('내 조건을 제휴 장학재단에 보낼까요?'), findsOneWidget);
    expect(_checked(tester), isFalse);
  });

  testWidgets('다크패턴 예시의 체크는 저장하는 내 조건에 들어가지 않는다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await openProfileForm(tester);
    expect(_checked(tester), isTrue);
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(repository.profile.toJson().keys, [
      'major',
      'semesters',
      'gpa',
      'credits',
      'toefl',
      'korean',
    ]);
    expect(find.text('다시 판정했어요 · 바뀐 공지는 없어요'), findsOneWidget);
  });

  testWidgets('설정 탭: 알림 설정 · 움직임 줄이기 · 출처가 한 화면에 있다', (tester) async {
    await pumpSeedApp(tester);
    await openTab(tester, '설정');

    for (final title in ['안 되는 공지는 알리지 않기', '교원 채용 공고 숨기기', '움직임 줄이기']) {
      expect(find.widgetWithText(SwitchListTile, title), findsOneWidget);
    }
    expect(
      find.text(
        '학생 개인 프로젝트 · 학교 공식 앱이 아니에요\n'
        '디자인 참고: 응용정보공학전공 홈페이지 · 글꼴: Paperlogy (SIL OFL 1.1)\n'
        '공지 조건 요약은 AI가 원문을 읽고 정리했어요. 신청하기 전에 꼭 원문을 확인하세요.',
      ),
      findsOneWidget,
    );
    await openProfileForm(tester);
    expect(find.textContaining('앱 설정'), findsNothing); // 내 조건에는 더 이상 없다
  });

  testWidgets('공지 다시 불러오기: 몇 건인지 알리고, 실패하면 실패했다고 알린다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await openTab(tester, '설정');
    await tester.tap(find.text('공지 다시 불러오기'));
    await tester.pumpAndSettle();
    expect(find.text('공지 6건을 다시 불러왔어요'), findsOneWidget);

    repository.fail = true;
    await tester.tap(find.text('공지 다시 불러오기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('공지를 불러오지 못했어요'), findsOneWidget);
  });

  testWidgets('시연 도구: 고르면 목록이 그 상태가 되고, 정상을 고르면 돌아온다', (tester) async {
    Future<void> pick(String label) async {
      await openTab(tester, '설정');
      await tester.tap(find.widgetWithText(ChoiceChip, label));
    }

    await pumpSeedApp(tester);
    await pick('오류');
    await tester.pumpAndSettle();
    expect(find.byType(NoticeListScreen), findsOneWidget);
    expect(find.byType(ErrorView), findsOneWidget);
    // 되돌리는 방법이 지금 있는 자리로 안내된다
    expect(find.textContaining('설정 탭 → 시연 도구 → 정상'), findsOneWidget);

    await pick('빈 목록');
    await tester.pumpAndSettle();
    expect(find.byType(EmptyView), findsOneWidget);

    await pick('로딩');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoadingView), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(LoadingView), findsNothing);

    await pick('정상');
    await tester.pumpAndSettle();
    expect(find.text(demoFirstTitle), findsOneWidget);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpSeedApp(tester, width: 320);
    await openTab(tester, '설정');
    expect(tester.takeException(), isNull);
  });
}
