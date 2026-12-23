// 받은 알림 테스트 — 마감 7일 이내 · 무엇을 알리나 · 읽음 · 알림 설정.
import 'dart:convert';

import 'package:final_starter/config.dart';
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/data/notice_repository.dart';
import 'package:final_starter/logic/alerts.dart';
import 'package:final_starter/logic/deadline.dart';
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/models/alert_settings.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/screens/alerts_screen.dart';
import 'package:final_starter/screens/notice_detail_screen.dart';
import 'package:final_starter/screens/settings_screen.dart';
import 'package:final_starter/widgets/dday_box.dart';
import 'package:final_starter/widgets/new_notice_banner.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

/// 평점만 2.8에 못 미치는 내 조건 → 2264(교환학생)가 미해당
const _lowGpa = Profile(
  major: '응용정보공학',
  semesters: 4,
  gpa: 2.7,
  credits: 15,
  toefl: 90,
  korean: true,
);

const _hiring = Notice(
  id: 2271,
  title: '견본 교원 채용',
  category: '채용',
  date: '2026-12-21',
);

Future<void> _demoArrival(WidgetTester tester) async {
  await tapDemoArrival(tester);
  await tester.pumpAndSettle();
}

Future<void> _saveLowGpa(WidgetTester tester) async {
  await openProfileForm(tester);
  await tester.enterText(profileField('전 학년 평점 (4.3)'), '2.7');
  await tapSave(tester);
  await tester.pumpAndSettle();
}

Future<void> _tapTooltip(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}

/// 설정 탭에서 [title] 스위치를 누르고 목록으로 돌아온다
Future<void> _toggleSetting(WidgetTester tester, String title) async {
  await openTab(tester, '설정');
  await tester.tap(findText(title));
  await tester.pumpAndSettle();
  await openTab(tester, '공지');
}

void main() {
  group('규칙', () {
    test('마감 7일 이내만 가까운 순으로 고른다', () {
      final items = [
        for (final (id, days) in [(1, 8), (2, 7), (3, null), (4, 0), (5, -1)])
          (notice: Notice(id: id), daysLeft: days),
      ];
      expect(dueSoon(items).map((d) => d.notice.id), [4, 2]);
    });

    test('안 되는 공지는 알리지 않기: 미해당 · 마감 · 다른 전공만 뺀다', () {
      Set<Verdict> announced(bool onlyEligible) => {
        for (final v in Verdict.values)
          if (shouldAnnounce(v, onlyEligible: onlyEligible)) v,
      };
      expect(announced(true), {
        Verdict.ok,
        Verdict.check,
        Verdict.all,
        Verdict.raw,
        Verdict.info,
      });
      expect(announced(false), Verdict.values.toSet());
    });

    test('알림이 온 때', () {
      final now = DateTime(2026, 12, 21, 12);
      String ago(Duration d) => timeAgo(now.subtract(d), now);
      expect(ago(const Duration(seconds: 59)), '방금');
      expect(ago(const Duration(minutes: 5)), '5분 전');
      expect(ago(const Duration(hours: 3)), '3시간 전');
      expect(ago(const Duration(days: 1)), '12/20');
    });
  });

  test('서버 요청: 알림 설정은 PATCH /settings로 저장하고, 빈 값은 처음 값으로 본다', () async {
    final sent = <http.Request>[];
    final repository = HttpNoticeRepository(
      client: MockClient((request) async {
        sent.add(request);
        return http.Response(
          request.method == 'GET' ? '{}' : request.body,
          200,
        );
      }),
    );
    final read = await repository.fetchSettings();
    expect((read.onlyEligible, read.hideHiring), (true, true));

    final saved = await repository.saveSettings(
      const AlertSettings(onlyEligible: false),
    );
    expect('${sent[1].method} ${sent[1].url.path}', 'PATCH /settings');
    expect(jsonDecode(sent[1].body), {
      'onlyEligible': false,
      'hideHiring': true,
      'deadlineAlert': false,
    });
    expect(saved.onlyEligible, isFalse);
  });

  testWidgets('새 공지: 종에 숫자가 뜨고, 열면 읽음이 된다', (tester) async {
    await pumpSeedApp(tester);
    await _demoArrival(tester);
    await _tapTooltip(tester, '받은 알림, 읽지 않은 알림 1건');

    expect(find.byType(NavigationBar), findsNothing); // 탭 막대가 가려진다
    expect(findText('새 공지'), findsOneWidget);
    expect(findText('읽지 않음'), findsOneWidget); // 보는 동안은 표시가 남는다
    expect(findText('방금'), findsOneWidget);
    expect(findText('지원 가능'), findsOneWidget);
    // 아이폰이 아니면 꺼 두어도 온다고 하지 않는다
    expect(findText('마감 알림은 아이폰 앱에서만 받을 수 있어요.'), findsOneWidget);

    await _tapTooltip(tester, '뒤로');
    expect(find.byTooltip('받은 알림'), findsOneWidget);
    expect(find.byType(NewNoticeBanner), findsNothing); // 이미 봤으니 배너도 닫힌다
    await _tapTooltip(tester, '받은 알림');
    expect(findText('읽지 않음'), findsNothing);
    expect(findText('새 공지'), findsOneWidget);
  });

  testWidgets('배너를 눌러 연 공지는 읽은 것으로 한다', (tester) async {
    await pumpSeedApp(tester);
    await _demoArrival(tester);
    await tester.tap(find.byType(NewNoticeBanner));
    await tester.pumpAndSettle();
    await _tapTooltip(tester, '뒤로');
    expect(find.byTooltip('받은 알림'), findsOneWidget);
  });

  testWidgets('안 되는 공지는 알리지 않기: 미해당 새 공지는 배너도 알림도 없고, 끄면 알린다', (tester) async {
    final repository = await pumpSeedApp(tester, profile: _lowGpa);
    await _demoArrival(tester);
    expect(find.byType(NewNoticeBanner), findsNothing);
    expect(find.byTooltip('받은 알림'), findsOneWidget);
    expect(findText('새 공지 1건이 왔지만 안 되는 공지라 알리지 않았어요'), findsOneWidget);

    await _toggleSetting(tester, '안 되는 공지는 알리지 않기');
    expect(repository.settings.onlyEligible, isFalse);
    await _demoArrival(tester);
    expect(find.byType(NewNoticeBanner), findsOneWidget);
    expect(find.byTooltip('받은 알림, 읽지 않은 알림 1건'), findsOneWidget);
  });

  testWidgets('지원 가능 → 미해당으로 바뀐 것은 스위치와 상관없이 알린다', (tester) async {
    await pumpSeedApp(tester);
    await _saveLowGpa(tester);
    await _tapTooltip(tester, '받은 알림, 읽지 않은 알림 1건');

    expect(findText('판정 바뀜'), findsOneWidget);
    expect(findText('지원 가능 →'), findsOneWidget);
    expect(findText('미해당'), findsOneWidget);
    expect(findTextContaining('평점 2.8 이상 필요'), findsOneWidget);

    await tester.tap(findText('판정 바뀜')); // 카드 어디를 눌러도 상세로 간다
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsOneWidget);
    await _tapTooltip(tester, '뒤로');
    expect(find.byType(AlertsScreen), findsOneWidget);
  });

  testWidgets('다른 탭에 있을 때 알림이 오면 공지 탭에 점이 뜬다', (tester) async {
    final repository = await pumpSeedApp(tester);
    Finder dot() => find.byWidgetPredicate(
      (w) => w is Badge && w.label == null && w.isLabelVisible,
    );
    await openTab(tester, '일정');
    expect(dot(), findsNothing);
    repository.notices.add(
      const Notice(id: 2270, title: '견본 새 공지', date: '2026-12-21'),
    );
    await tester.pump(const Duration(seconds: pollSeconds));
    await tester.pumpAndSettle();
    expect(dot(), findsOneWidget);
    await openTab(tester, '공지');
    expect(dot(), findsNothing); // 공지 화면에서는 종의 숫자로 본다
    expect(find.byTooltip('받은 알림, 읽지 않은 알림 1건'), findsOneWidget);
  });

  testWidgets('마감 7일 이내: 담아 둔 공지 중 7일 안에 끝나는 것만 보인다', (tester) async {
    await pumpSeedApp(tester, planned: [2261, 2250, 2253, 2265]);
    await _tapTooltip(tester, '받은 알림');
    // 12월 21일 기준 2261(12/28)만 7일 안이다
    expect(tester.widget<DdayBox>(find.byType(DdayBox)).daysLeft, 7);
    expect(findText('마감 7일 이내 · 지원 예정'), findsOneWidget);
    expect(findText('아직 받은 알림이 없어요'), findsOneWidget);
  });

  testWidgets('교원 채용 공고 숨기기: 목록과 알림 모두 숨기고, 끄면 모두 보인다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository.notices.add(_hiring);
    await tester.pump(const Duration(seconds: pollSeconds));
    await tester.pumpAndSettle();
    expect(find.byType(NewNoticeBanner), findsNothing);
    expect(findText('교원 채용 공고 1건은 숨겼어요'), findsOneWidget);

    await _tapTooltip(tester, '받은 알림');
    expect(findText('견본 교원 채용'), findsNothing);
    // 받은 알림의 설정 버튼은 설정 탭으로 간다
    await _tapTooltip(tester, '알림 설정');
    expect(find.byType(AlertsScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(findText('교원 채용 공고 숨기기'));
    await tester.pumpAndSettle();
    expect(repository.settings.hideHiring, isFalse);

    await openTab(tester, '공지');
    expect(find.byType(NewNoticeBanner), findsOneWidget); // 가려 두었던 배너가 나와
    await tester.pump(NewNoticeBanner.stay); // 목록으로 합쳐진다
    await tester.pumpAndSettle();
    expect(findTextContaining('교원 채용 공고'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == 2271),
      findsOneWidget,
    );
    await _tapTooltip(tester, '받은 알림, 읽지 않은 알림 1건');
    expect(findText('견본 교원 채용'), findsOneWidget);
  });

  testWidgets('알림 설정: 저장에 실패하면 스위치를 되돌리고 바로 아래에서 알린다', (tester) async {
    final repository = await pumpSeedApp(tester);
    repository.failSettings = true;
    await openTab(tester, '설정');
    await tester.tap(findText('교원 채용 공고 숨기기'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<Switch>(find.byType(Switch))
          .take(2) // 알림 설정 2개
          .map((s) => s.value),
      everyElement(isTrue),
    );
    expect(findTextContaining('저장하지 못해서 되돌렸어요'), findsOneWidget);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpSeedApp(
      tester,
      profile: demoProfile,
      width: 320,
      planned: [2261],
    );
    await _demoArrival(tester);
    await _saveLowGpa(tester);
    await _tapTooltip(tester, '받은 알림, 읽지 않은 알림 2건');
    expect(find.byType(DdayBox), findsOneWidget);
    await _tapTooltip(tester, '알림 설정');
    expect(tester.takeException(), isNull);
  });
}
