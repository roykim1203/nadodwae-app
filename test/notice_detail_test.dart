// 상세 화면 테스트 — 왜 그렇게 판정했는지(조건 줄 · 원문 근거)가 보이고, 원문 링크가 복사되는지 확인한다.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/models/period.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/screens/notice_detail_screen.dart';
import 'package:final_starter/widgets/band_card.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:final_starter/widgets/plan_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 목록에서 공지 번호 [id] 카드를 눌러 상세를 연다
Future<void> _open(
  WidgetTester tester,
  int id, {
  Profile profile = demoProfile,
  double width = 390,
  FakeDevice? device,
}) async {
  await pumpSeedApp(tester, profile: profile, width: width, device: device);
  await tester.tap(
    find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == id),
  );
  await tester.pumpAndSettle();
  expect(find.byType(NoticeDetailScreen), findsOneWidget);
}

/// 여러 모양이 섞인 글자(Text.rich)까지 찾는다
Finder _rich(String text) => findTextContaining(text);

void main() {
  testWidgets('지원 가능: 판정 · 조건 줄 · 기간 · 방법 · 참고 · 원문 근거가 보인다', (tester) async {
    await _open(tester, 2264);

    expect(findText('지원 가능'), findsOneWidget);
    expect(findText('조건 4개를 모두 충족해요.'), findsOneWidget);
    expect(findText('12/28(월) ~ 1/4(월)'), findsOneWidget);
    expect(findText('12/28 시작 · 마감 D-14'), findsOneWidget);
    expect(findTextContaining('AI가 원문을 읽고 짧게 줄였어요'), findsOneWidget);
    expect(findText('서류를 컬러 PDF 한 파일로 묶어 이메일로 제출'), findsOneWidget);
    expect(findText('지원 조건 4개'), findsOneWidget);
    expect(findText('전 학년 평점 2.8/4.3 이상'), findsOneWidget);
    expect(_rich('충족 · 내 평점 3.2'), findsOneWidget);
    expect(_rich('오사카대는 JLPT N1만 인정'), findsOneWidget);
    expect(_rich('전 학년 평점이 2.8/4.3 (백분율 84점)'), findsOneWidget);
  });

  testWidgets('조건 줄: 미충족과 비워 둔 칸을 글자로 구분한다', (tester) async {
    await _open(
      tester,
      2264,
      profile: const Profile(major: '국제통상', semesters: 4, gpa: 2.7),
    );

    expect(findText('미해당'), findsOneWidget);
    expect(findText('전 학년 평점 2.8/4.3 이상 조건이 맞지 않아요.'), findsOneWidget);
    expect(_rich('미충족 · 내 평점 2.7'), findsOneWidget);
    expect(_rich('확인 필요 · TOEFL 점수를 비워 뒀어요'), findsOneWidget);
  });

  testWidgets('확인 필요: 충족과 확인 필요 개수를 알려 준다', (tester) async {
    await _open(tester, 2250);
    expect(findText('충족 3개 · 확인 필요 2개예요. 아래에서 확인해 주세요.'), findsOneWidget);
  });

  testWidgets('누구나: 원문에 날짜가 없으면 없다고 알려 준다', (tester) async {
    await _open(tester, 2265);
    expect(findText('원문에 날짜가 적혀 있지 않아요'), findsOneWidget);
    expect(findTextContaining('지원 조건'), findsNothing);
    expect(findText('원문 근거'), findsNothing);
  });

  testWidgets('조건 미정리: 지어낸 내용 없이 원문 확인만 안내한다', (tester) async {
    await tester.pumpWidget(
      AppRoot(
        repository: FakeNoticeRepository(
          seed: const [Notice(id: 9, title: '견본 공지', link: '')],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NoticeCard));
    await tester.pumpAndSettle();

    expect(findText('조건 미정리'), findsOneWidget);
    expect(findText('신청 기간'), findsNothing);
    // 링크를 읽지 못한 공지는 버튼을 끄고 이유를 보여 준다
    expect(findText('원문 링크가 없어요'), findsOneWidget);
    expect(findText('원문 열기'), findsNothing);
  });

  testWidgets('조건을 정리하지 않은 공지도 목록에 기간이 있으면 보여 주고, 올라온 곳을 적는다', (tester) async {
    await pumpSeedApp(tester, notices: [demoNotice(2259)]);
    await tester.tap(find.byType(NoticeCard));
    await tester.pumpAndSettle();
    expect(findText('조건 미정리'), findsOneWidget);
    expect(findText('12/22(화) ~ 12/28(월)'), findsOneWidget);
    expect(findTextContaining('GLC 공지 게시판'), findsOneWidget);
  });

  testWidgets('글로벌인재대학 제외: 내 소속과 함께 미충족으로 보인다', (tester) async {
    await pumpSeedApp(tester, notices: [demoNotice(1945040)]);
    await tester.tap(find.byType(NoticeCard));
    await tester.pumpAndSettle();
    expect(findText('글로벌인재대학 제외 (소속 대학에서 따로 배정) 조건이 맞지 않아요.'), findsOneWidget);
    expect(_rich('미충족 · 내 소속 글로벌인재대학'), findsOneWidget);
  });

  testWidgets('위쪽: 분류 · 안내 알약과 날짜 · 출처만 있고, 아래로 내려도 뒤로 가기가 남는다', (
    tester,
  ) async {
    await pumpSeedApp(tester, notices: [demoNotice(100506)]);
    await tester.tap(find.byType(NoticeCard));
    await tester.pumpAndSettle();
    final pills = tester.widgetList<BandPill>(find.byType(BandPill));
    expect(pills.map((p) => p.text), ['전공', '행사 종료']); // 12/2에 끝난 전시회 안내
    expect(findText('2026.12.22 · 응용정보공학전공 홈페이지'), findsOneWidget);
    expect(findText('판정 결과'), findsNothing);

    tester.view.physicalSize = const Size(390, 500);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byTooltip('뒤로')).dy, lessThan(20));
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsNothing);
  });

  testWidgets('끝난 공지는 담기를 보이지 않고, 이미 담았으면 뺄 수 있다', (tester) async {
    await _open(tester, 2253);
    expect(findText('마감'), findsWidgets);
    expect(find.byType(PlanButton), findsNothing);
    expect(findText('원문 열기'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpSeedApp(tester, planned: [2253]);
    await tester.tap(
      find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == 2253),
    );
    await tester.pumpAndSettle();
    expect(findText('지원 예정에서 빼기'), findsOneWidget);
  });

  testWidgets('지원할 수 없는 공지는 담기 대신 원문 열기를 진하게 권한다', (tester) async {
    Finder filled(String label) => find.ancestor(
      of: findText(label),
      matching: find.byWidgetPredicate((w) => w is FilledButton),
    );
    await _open(tester, 2264); // 지원 가능
    expect(filled('지원 예정에 담기'), findsOneWidget);
    expect(filled('원문 열기'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await _open(
      tester,
      2264,
      profile: const Profile(major: '국제통상', semesters: 4, gpa: 2.7),
    );
    expect(findText('지원 예정에 담기'), findsOneWidget);
    expect(filled('지원 예정에 담기'), findsNothing);
    expect(filled('원문 열기'), findsOneWidget);
  });

  testWidgets('안내 공지: 핵심 내용과 일정을 보이고, 조건 · AI 후보 · 담기는 보이지 않는다', (
    tester,
  ) async {
    await pumpSeedApp(tester, notices: [demoNotice(1945058)]);
    await tester.tap(find.byType(NoticeCard));
    await tester.pumpAndSettle();

    // 판정 카드가 없고, 핵심 내용이 띠에 겹친 첫 카드다. "안내"는 띠의 작은 알약으로만
    expect(find.widgetWithText(BandPill, '안내'), findsOneWidget);
    expect(findText('안내'), findsOneWidget);
    expect(findText('내 조건으로 보면'), findsNothing);
    expect(findTextContaining('신청 없이 확인하는 공지'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(BandCard).last,
        matching: findText('핵심 내용'),
      ),
      findsOneWidget,
    );
    expect(findText('핵심 내용'), findsOneWidget);
    expect(findText('강의정보공유설문을 끝내야 성적이 보임'), findsOneWidget);
    // 내용이 한 화면보다 짧아도 남색 띠가 위의 뒤로 가기를 덮지 않게 목록 자리에서 자른다
    final list = find.byType(ListView);
    final clip = find.ancestor(of: list, matching: find.byType(ClipRect)).first;
    expect(tester.getRect(clip), tester.getRect(list));
    expect(
      tester.getRect(find.byTooltip('뒤로')).bottom,
      lessThanOrEqualTo(tester.getRect(clip).top),
    );
    expect(findTextContaining('AI가 원문을 읽고'), findsNothing); // 신청할 것이 없다
    expect(_rich('12/29(화)  성적 확인 · 정정 시작'), findsOneWidget);
    expect(findText('원문 링크 복사'), findsOneWidget);
    for (final hidden in ['지원 조건', 'AI로 조건 후보', '지원 예정', '신청 기간']) {
      expect(findTextContaining(hidden), findsNothing, reason: hidden);
    }
  });

  testWidgets('끝난 행사 안내: "안내" 대신 "행사 종료", 다른 전공 것이면 그것도 알린다', (tester) async {
    // 2256: 12/16에 끝난 GLC 행사 · 3483550: 11/12에 끝난 바이오생활공학 특강
    await pumpSeedApp(tester, notices: [demoNotice(2256), demoNotice(3483550)]);
    for (final (id, other) in [(2256, false), (3483550, true)]) {
      await tester.tap(
        find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == id),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(BandPill, '행사 종료'), findsOneWidget);
      expect(find.widgetWithText(BandPill, '안내'), findsNothing);
      expect(
        find.widgetWithText(BandPill, '다른 전공'),
        other ? findsOneWidget : findsNothing,
      );
      expect(findText('내 조건으로 보면'), findsNothing);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('새로 수집해 핵심 내용이 없는 공지는 아직 정리하지 않았다고 알린다', (tester) async {
    await pumpSeedApp(tester, notices: const [Notice(id: 9, title: '견본')]);
    await tester.tap(find.byType(NoticeCard));
    await tester.pumpAndSettle();
    expect(findText('아직 내용을 정리하지 않은 공지예요. 원문에서 확인해 주세요.'), findsOneWidget);
    expect(findTextContaining('AI가 원문을 읽고'), findsNothing);
  });

  group('원문 열기 · 링크 복사', () {
    /// 기기 클립보드 대신 받은 글자를 돌려준다. [fail]이면 복사를 막은 브라우저를 흉내 낸다
    List<String> mockClipboard(WidgetTester tester, {bool fail = false}) {
      final copied = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          if (fail) throw PlatformException(code: 'copy_fail');
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      return copied;
    }

    testWidgets('원문 열기: 그 공지의 주소를 연다', (tester) async {
      final copied = mockClipboard(tester);
      final device = FakeDevice();
      await _open(tester, 2264, device: device);
      await tester.tap(findText('원문 열기'));
      await tester.pumpAndSettle();

      expect(device.opened, [
        'https://glc.yonsei.ac.kr/?kboard_content_redirect=2264',
      ]);
      expect(copied, isEmpty);
    });

    testWidgets('원문을 열지 못하면 링크를 복사하고 알려 준다', (tester) async {
      final copied = mockClipboard(tester);
      await _open(tester, 2264, device: FakeDevice(canOpen: false));
      await tester.tap(findText('원문 열기'));
      await tester.pumpAndSettle();

      expect(copied, hasLength(1));
      expect(findTextContaining('열지 못해서 링크를 복사했어요'), findsOneWidget);
    });

    testWidgets('누르면 그 공지의 주소가 복사되고 알려 준다', (tester) async {
      final copied = mockClipboard(tester);
      await _open(tester, 2264);
      await tester.tap(findText('원문 링크 복사'));
      await tester.pumpAndSettle();

      expect(copied, [
        'https://glc.yonsei.ac.kr/?kboard_content_redirect=2264',
      ]);
      expect(findTextContaining('원문 링크를 복사했어요'), findsOneWidget);
    });

    testWidgets('복사에 실패하면 복사했다고 하지 않고 주소를 보여 준다', (tester) async {
      mockClipboard(tester, fail: true);
      await _open(tester, 2264);
      await tester.tap(findText('원문 링크 복사'));
      await tester.pumpAndSettle();

      expect(findTextContaining('원문 링크를 복사했어요'), findsNothing);
      expect(findTextContaining('복사하지 못했어요'), findsOneWidget);
    });
  });

  testWidgets('뒤로 가기: 목록으로 돌아온다', (tester) async {
    await _open(tester, 2264);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsNothing);
    expect(find.byType(NoticeCard), findsNWidgets(6));
  });

  group('화면 전환', () {
    double left(WidgetTester tester) =>
        tester.getTopLeft(find.byType(NoticeDetailScreen)).dx;

    testWidgets('오른쪽에서 밀려 들어온다', (tester) async {
      await pumpSeedApp(tester);
      await tester.tap(find.byType(NoticeCard).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(left(tester), greaterThan(0));
      await tester.pumpAndSettle();
      expect(left(tester), 0);
    });

    testWidgets('왼쪽 끝에서 오른쪽으로 밀면 뒤로 가고, 조금만 밀면 그대로 있다', (tester) async {
      await _open(tester, 2264);
      await tester.dragFrom(const Offset(5, 400), const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(find.byType(NoticeDetailScreen), findsOneWidget);

      await tester.dragFrom(const Offset(5, 400), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(find.byType(NoticeDetailScreen), findsNothing);
      expect(find.byType(NoticeCard), findsNWidgets(6));
    });

    testWidgets('움직임 줄이기면 열 때도 닫을 때도 바로 바뀐다', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpSeedApp(tester);
      await tester.tap(find.byType(NoticeCard).first);
      await tester.pump();
      await tester.pump();
      expect(left(tester), 0);

      await tester.tap(find.byTooltip('뒤로'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(NoticeDetailScreen), findsNothing);
    });
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, 2250, width: 360); // 넘치면 여기서 오류가 나 실패한다
  });

  test('원문 근거: 강조할 부분만 나누고, 문장에 없으면 그대로 둔다', () {
    List<String?> texts(String evidence, String hl) => [
      for (final span in evidenceSpans(evidence, hl)) span.text,
    ];
    expect(texts('평점이 2.8/4.3 이상', '2.8/4.3'), ['평점이 ', '2.8/4.3', ' 이상']);
    expect(texts('평점이 2.8 이상', '3.0'), ['평점이 2.8 이상']);
    expect(texts('평점이 2.8 이상', ''), ['평점이 2.8 이상']);
  });

  test('신청 기간: 요일을 붙이고, 한쪽만 있으면 그쪽만 쓴다', () {
    String period(String start, String end) =>
        periodText((start: start, end: end));
    expect(period('2026-12-28', '2027-01-04'), '12/28(월) ~ 1/4(월)');
    expect(period('', '2027-01-05'), '~ 1/5(화)');
    expect(period('2026-12-27', ''), '12/27(일) ~');
    expect(period('', ''), '');
  });
}
