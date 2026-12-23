// 마감 알림 테스트 — 언제 무엇을 예약하는지(순수 함수)와, 스위치 · 담기에 따라 다시 예약하는지 확인한다.
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/logic/reminders.dart';
import 'package:final_starter/models/alert_settings.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/screens/notice_detail_screen.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// 1월 5일이 마감인 공지
ReminderItem _item(
  int id, {
  Verdict verdict = Verdict.ok,
  bool planned = false,
  DateTime? deadline,
}) => (
  notice: Notice(id: id, title: '견본 공지'),
  deadline: deadline ?? DateTime(2027, 1, 5),
  verdict: verdict,
  planned: planned,
);

/// 한국 시간 [day]일(1월) [hour]시. 테스트를 돌리는 컴퓨터의 시간대와 상관없게 UTC로 만든다
DateTime _seoul(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2027, 1, day, hour - 9, minute);

final _before = _seoul(1, 0);

Future<void> _switch(WidgetTester tester) async {
  await tester.tap(find.text('마감 알림 받기'));
  await tester.pumpAndSettle();
}

bool _isOn(WidgetTester tester) => tester
    .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, '마감 알림 받기'))
    .value;

void main() {
  test('담은 공지: 3일 전 · 1일 전 · 당일, 문구에 판정과 마감일이 있다', () {
    final all = remindersOf([_item(7, planned: true)], _before);
    expect(all.map((r) => r.day), [
      DateTime(2027, 1, 2),
      DateTime(2027, 1, 4),
      DateTime(2027, 1, 5),
    ]);
    expect(all.map((r) => r.title), [
      '3일 뒤 마감 · 견본 공지',
      '내일 마감 · 견본 공지',
      '오늘 마감 · 견본 공지',
    ]);
    expect(all.first.body, '지원 가능 · 1/5까지 · 담아 둔 공지');
    expect(all.map((r) => r.id).toSet(), hasLength(3));
  });

  test('담지 않은 공지: 지원 가능 · 누구나만 3일 전에 한 번', () {
    for (final v in Verdict.values) {
      final all = remindersOf([_item(1, verdict: v)], _before);
      final expected = v == Verdict.ok || v == Verdict.all ? 1 : 0;
      expect(all, hasLength(expected), reason: v.label);
    }
    final one = remindersOf([_item(1)], _before).single;
    expect((one.day, one.body), (DateTime(2027, 1, 2), '지원 가능 · 1/5까지'));
  });

  test('안내와 안 되는 공지는 담아 두었어도 예약하지 않는다', () {
    for (final v in Verdict.values) {
      final all = remindersOf([_item(1, verdict: v, planned: true)], _before);
      final skipped = v == Verdict.info || v.isBlocked;
      expect(all, hasLength(skipped ? 0 : 3), reason: v.label);
    }
  });

  test('지난 시각은 뺀다: 한국 시간 오전 9시가 기준이다', () {
    Iterable<int> days(DateTime now) =>
        remindersOf([_item(1, planned: true)], now).map((r) => r.day.day);
    expect(days(_seoul(2, 8, 59)), [2, 4, 5]);
    expect(days(_seoul(2, 9)), [4, 5]);
    expect(days(_seoul(5, 10)), isEmpty);
  });

  test('가까운 순으로 60개까지, 같은 날이면 담은 공지가 먼저', () {
    final all = remindersOf([
      for (var i = 0; i < 80; i++)
        _item(i + 10, deadline: DateTime(2027, 1, 5 + 80 - i)),
      _item(1, planned: true),
      _item(2),
    ], _before);
    expect(all, hasLength(maxReminders));
    expect(all.take(2).map((r) => r.id), ['1-3', '2-3']);
    final days = [for (final r in all) r.day];
    expect(days, [...days]..sort());
  });

  testWidgets('스위치를 켜면 예약하고, 담으면 다시 예약하고, 끄면 지운다', (tester) async {
    final device = FakeDevice();
    final repository = await pumpSeedApp(tester, device: device);
    expect(device.scheduled, [isEmpty]); // 꺼져 있으면 남은 예약을 지운다

    await openTab(tester, '설정');
    expect(_isOn(tester), isFalse);
    await _switch(tester);
    expect(repository.settings.deadlineAlert, isTrue);
    final first = device.scheduled.last;
    expect(first.map((r) => r.id), ['2258-3', '2261-3', '2264-3']);

    await openTab(tester, '공지');
    await tester.tap(
      find.byWidgetPredicate((w) => w is NoticeCard && w.notice.id == 2264),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailScreen), findsOneWidget);
    await tester.tap(find.text('지원 예정에 담기'));
    await tester.pumpAndSettle();
    expect(device.scheduled.last, hasLength(first.length + 2));

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await openTab(tester, '설정');
    await _switch(tester);
    expect(device.scheduled.last, isEmpty);
    expect(repository.settings.deadlineAlert, isFalse);
  });

  testWidgets('권한을 거절하면 스위치가 꺼진 채로 있고, 켜는 방법을 알려 준다', (tester) async {
    final device = FakeDevice(allowsAlerts: false);
    final repository = await pumpSeedApp(tester, device: device);
    await openTab(tester, '설정');
    await _switch(tester);
    expect(_isOn(tester), isFalse);
    expect(repository.settings.deadlineAlert, isFalse);
    expect(find.textContaining('아이폰 설정 → 알림 → 나도돼에서 켜 주세요'), findsOneWidget);
    expect(device.scheduled.expand((r) => r), isEmpty);
  });

  testWidgets('켜 둔 채로 앱을 켜면, 스위치를 읽은 다음에 바로 다시 예약한다', (tester) async {
    final device = FakeDevice();
    final repository = FakeNoticeRepository(
      seed: [const Notice(id: 1, title: '견본', end: '2027-01-05')],
      planned: const [1],
    )..settings = const AlertSettings(deadlineAlert: true);
    await tester.pumpWidget(
      AppRoot(
        repository: repository,
        device: device,
        today: DateTime(2026, 12, 21),
      ),
    );
    await tester.pumpAndSettle();
    // 읽는 사이에 예약을 비우지 않고 한 번에 맞춘다
    expect(device.scheduled, hasLength(1));
    expect(device.scheduled.single, hasLength(3));
  });

  testWidgets('시연 도구: 10초 뒤 알림을 보내고 앱을 닫아 보라고 알려 준다', (tester) async {
    final device = FakeDevice();
    await pumpSeedApp(tester, device: device);
    await openTab(tester, '설정');
    await tester.tap(find.text('10초 뒤 알림 보내 보기'));
    await tester.pumpAndSettle();
    expect(device.tests, 1);
    expect(find.textContaining('앱을 닫고 기다려 보세요'), findsOneWidget);
  });

  testWidgets('아이폰이 아니면 스위치와 시연 버튼 대신 이유를 보인다', (tester) async {
    await pumpSeedApp(tester);
    await openTab(tester, '설정');
    expect(find.text('마감 알림 받기'), findsNothing);
    expect(find.text('10초 뒤 알림 보내 보기'), findsNothing);
    expect(find.textContaining('마감 알림은 아이폰 앱에서만'), findsOneWidget);
  });
}
