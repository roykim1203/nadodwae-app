// 휴대폰에 저장 테스트 — 앱을 껐다 켜도 내 조건 · 지원 예정 · 알림 설정이 남고, 깨진 값은 버리는지 확인한다.
import 'dart:convert';

import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/data/notice_repository.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/alert_settings.dart';
import 'package:final_starter/models/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

const _mine = Profile(major: '국제통상', semesters: 2, gpa: 3.7);

void main() {
  group('데모 모드의 아이폰', () {
    test('앱을 껐다 켜도 셋이 남고, 공지 데이터는 저장하지 않는다', () async {
      final phone = FakeDevice();
      final before = MemoryNoticeRepository(device: phone);
      await before.saveProfile(_mine);
      await before.saveSettings(const AlertSettings(hideHiring: false));
      await before.addPlan(2264);
      await before.removePlan((await before.addPlan(2258)).id);
      expect((jsonDecode(phone.state!) as Map).keys, [
        'profile',
        'settings',
        'plans',
      ]);

      final after = MemoryNoticeRepository(device: phone); // 앱을 다시 켰다
      expect((await after.fetchProfile()).toJson(), _mine.toJson());
      expect((await after.fetchSettings()).hideHiring, isFalse);
      final plans = await after.fetchPlans();
      expect(plans.map((p) => p.noticeId), [2264]);
      final added = await after.addPlan(2250);
      expect(added.id, isNot(plans.single.id)); // 되살린 것과 번호가 겹치지 않는다
    });

    test('읽을 수 없거나 모양이 틀린 값은 버리고 처음 값을 쓴다', () async {
      for (final broken in [
        '깨진 글자',
        '[]',
        '{"profile": {}, "settings": {}, "plans": []}',
        '{"profile": {"major": "국제통상"}, "settings": {}, "plans": ["글자"]}',
        '{"profile": {"major": "국제통상"}, "plans": []}',
      ]) {
        final phone = FakeDevice()..state = broken;
        final repository = MemoryNoticeRepository(device: phone);
        final profile = await repository.fetchProfile();
        expect(profile.major, demoProfile.major, reason: broken);
        expect(await repository.fetchPlans(), isEmpty, reason: broken);
        expect(phone.state, isNull, reason: broken);
      }
    });

    test('지우면 저장한 것이 없어지고 처음 값으로 돌아간다', () async {
      final phone = FakeDevice();
      final repository = MemoryNoticeRepository(device: phone);
      await repository.saveProfile(_mine);
      await repository.addPlan(2264);
      await repository.resetMine();
      expect(phone.state, isNull);
      expect((await repository.fetchProfile()).major, demoProfile.major);
      expect(await repository.fetchPlans(), isEmpty);
    });
  });

  test('서버를 쓸 때의 지우기: 내 조건과 설정을 처음 값으로, 지원 예정은 모두 뺀다', () async {
    final sent = <String>[];
    final repository = HttpNoticeRepository(
      client: MockClient((request) async {
        sent.add('${request.method} ${request.url.path}');
        return http.Response.bytes(
          request.method == 'GET'
              ? utf8.encode('[{"id": 3, "noticeId": 2264}]')
              : request.bodyBytes,
          200,
        );
      }),
    );
    await repository.resetMine();
    expect(sent, [
      'PATCH /profile',
      'PATCH /settings',
      'GET /plans',
      'DELETE /plans/3',
    ]);
  });

  testWidgets('설정의 내 조건 지우기: 한 번 더 묻고, 취소하면 그대로 둔다', (tester) async {
    final repository = await pumpSeedApp(
      tester,
      profile: _mine,
      planned: const [2264],
    );
    Future<void> answer(String label) async {
      await tester.tap(find.widgetWithText(OutlinedButton, '내 조건 지우기'));
      await tester.pumpAndSettle();
      expect(find.text('내 조건을 지울까요?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, label));
      await tester.pumpAndSettle();
    }

    await openTab(tester, '설정');
    await answer('취소');
    expect((repository.profile, repository.plans.length), (_mine, 1));

    await answer('지우기');
    expect((repository.profile, repository.plans.length), (demoProfile, 0));
    expect(find.text('내 조건을 지우고 처음 값으로 돌렸어요'), findsOneWidget);
    await openProfileForm(tester);
    expect(find.text('응용정보공학'), findsOneWidget); // 화면도 바뀐다

    repository.failSettings = true;
    await openTab(tester, '설정');
    await answer('지우기');
    expect(find.textContaining('지우지 못했어요'), findsOneWidget);
  });

  testWidgets('휴대폰에만 저장한다는 안내는 정말 그럴 때만 보인다', (tester) async {
    final notice = find.textContaining('이 휴대폰에만 저장하고');
    for (final savesOnPhone in [true, false]) {
      longScreen(tester);
      await tester.pumpWidget(
        AppRoot(
          key: ValueKey(savesOnPhone),
          repository: FakeNoticeRepository(savesOnPhone: savesOnPhone),
        ),
      );
      await tester.pumpAndSettle();
      await openTab(tester, '설정');
      expect(notice, savesOnPhone ? findsOneWidget : findsNothing);
    }
  });
}
