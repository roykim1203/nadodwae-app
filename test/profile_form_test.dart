// 내 조건 화면 테스트 — 입력 검증 · 저장 · 다시 판정 · 저장 실패. 가짜 Repository라 서버 없이 돈다.
import 'dart:convert';

import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/data/notice_repository.dart';
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/screens/notice_list_screen.dart';
import 'package:final_starter/screens/profile_form_screen.dart';
import 'package:final_starter/viewmodels/notice_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

const _optional = ['이수한 학기', '전 학년 평점 (4.3)', '직전 학기 이수 학점', 'TOEFL iBT'];

/// 지금 칸에 들어 있는 글자
String _textIn(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(
        of: profileField(label),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

/// 목록 화면이 보고 있는 ViewModel
NoticeViewModel _noticeVm(WidgetTester tester) =>
    tester.element(find.byType(NoticeListScreen)).read<NoticeViewModel>();

void main() {
  test('평점: 0.0~4.3, 소수 둘째 자리까지', () {
    for (final ok in ['', ' ', '0', '0.0', '3.25', '4.3', '4.30']) {
      expect(gpaError(ok), isNull, reason: '"$ok"는 통과해야 한다');
    }
    for (final bad in ['4.31', '4.5', '5', '-1', '3.', '.5', '삼점이', '33']) {
      expect(gpaError(bad), '0.0~4.3 사이로', reason: bad);
    }
    expect(gpaError('3.255'), '소수 둘째 자리까지');
  });

  test('정수 칸: 0부터 최댓값까지만', () {
    for (final ok in ['', '0', '12', ' 7 ']) {
      expect(integerError(ok, 12), isNull, reason: '"$ok"는 통과해야 한다');
    }
    for (final bad in ['13', '-1', '3.5', '네', '99999999999999999999999']) {
      expect(integerError(bad, 12), '0~12 사이 정수로', reason: bad);
    }
  });

  test('칸마다 쓰는 공지 수: 졸업 시기는 학기, 전공 배정 · 소속은 전공으로 세고 같은 공지는 한 번만', () {
    int count(String field) => countNoticesUsing(field, demoConditions);
    Set<int> ids(Set<String> fields) => {
      for (final c in demoConditions)
        if (fields.contains(c.field)) c.noticeId,
    };
    expect(count('semesters'), ids({'semesters', 'gradNot'}).length);
    expect(count('major'), ids({'majorAssigned', 'majorIn'}).length);
    // 2264는 학기 수료와 졸업 시기 두 줄이 모두 학기를 쓰지만 한 건이다
    expect(count('semesters'), 17);
    expect(count('glc'), 0); // 소속은 내 조건에서 묻지 않는다
    expect(count('toefl'), 1);
    expect(count('unknown'), 0);
  });

  test('저장 요청: PATCH /profile에 비운 칸을 null로 보낸다', () async {
    late http.Request sent;
    final repository = HttpNoticeRepository(
      client: MockClient((request) async {
        sent = request;
        return http.Response.bytes(request.bodyBytes, 200);
      }),
    );
    final saved = await repository.saveProfile(const Profile(major: '문화미디어'));

    expect(sent.method, 'PATCH');
    expect(sent.url.path, '/profile');
    expect(jsonDecode(utf8.decode(sent.bodyBytes)), {
      'major': '문화미디어',
      'semesters': null,
      'gpa': null,
      'credits': null,
      'toefl': null,
      'korean': null,
    });
    expect(saved.major, '문화미디어');
    expect(saved.gpa, isNull);
  });

  testWidgets('열면 저장된 내 조건과 칸마다 쓰는 공지 수가 보인다', (tester) async {
    await pumpSeedApp(tester);
    await openProfileForm(tester);

    expect(find.text('응용정보공학'), findsOneWidget);
    expect(
      [for (final f in _optional) _textIn(tester, f)],
      ['4', '3.2', '18', '90'],
    );
    expect(find.text('필수'), findsOneWidget); // 전공만 필수다
    expect(find.text('공지 4건이 써요'), findsOneWidget); // 이수한 학기
    expect(find.textContaining('실명과 학번은 받지 않아요'), findsOneWidget);
  });

  testWidgets('평점 4.5는 칸 아래에 안내가 뜨고 저장하지 않는다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await openProfileForm(tester);
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '4.5');
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(find.text('0.0~4.3 사이로'), findsOneWidget);
    expect(find.byType(ProfileFormScreen), findsOneWidget);
    expect(repository.profile.gpa, 3.2);

    // 고치면 안내가 사라진다
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '4.3');
    await tester.pumpAndSettle();
    expect(find.text('0.0~4.3 사이로'), findsNothing);
  });

  testWidgets('선택 칸을 모두 비워도 저장되고, 비운 칸은 null이다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await openProfileForm(tester);
    for (final label in _optional) {
      await tester.enterText(profileField(label), '');
    }
    await tester.tap(find.text('안 적음'));
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ProfileFormScreen), findsNothing);
    final saved = repository.profile;
    expect(saved.major, '응용정보공학');
    expect([
      saved.semesters,
      saved.gpa,
      saved.credits,
      saved.toefl,
      saved.korean,
    ], everyElement(isNull));
    // 비웠다고 미해당이 되는 공지는 없다
    expect(
      _noticeVm(tester).changes.map((c) => c.to),
      everyElement(Verdict.check),
    );
  });

  testWidgets('평점 3.2 → 2.7이면 바뀐 공지는 2264 하나이고, 이전 판정도 남는다', (tester) async {
    await pumpSeedApp(tester);
    await openProfileForm(tester);
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '2.7');
    await tapSave(tester);
    await tester.pumpAndSettle();

    final change = _noticeVm(tester).changes.single;
    expect(change.notice.id, 2264);
    expect((change.from, change.to), (Verdict.ok, Verdict.no));
    expect(
      find.text('판정이 바뀐 공지 1건 · ${change.notice.title} → 미해당'),
      findsOneWidget,
    );
  });

  testWidgets('그대로 저장하면 바뀐 공지가 없다고 알려 준다', (tester) async {
    await pumpSeedApp(tester);
    await openProfileForm(tester);
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(find.text('다시 판정했어요 · 바뀐 공지는 없어요'), findsOneWidget);
  });

  testWidgets('전공을 배정 전으로 바꿔 저장할 수 있다', (tester) async {
    final repository = await pumpSeedApp(tester);
    await openProfileForm(tester);
    await tester.tap(profileField('전공'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('아직 배정 전').last);
    await tester.pumpAndSettle();
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(repository.profile.major, '');
    expect(_noticeVm(tester).changes.map((c) => c.notice.id), [2261, 2258]);
  });

  testWidgets('저장에 실패하면 입력값을 그대로 두고 알린다', (tester) async {
    await pumpSeedApp(tester, failSave: true);
    await openProfileForm(tester);
    await tester.enterText(profileField('전 학년 평점 (4.3)'), '2.7');
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ProfileFormScreen), findsOneWidget);
    expect(_textIn(tester, '전 학년 평점 (4.3)'), '2.7');
    expect(find.textContaining('저장하지 못했어요'), findsOneWidget);
    expect(find.text('저장하고 다시 판정'), findsOneWidget); // 다시 누를 수 있다
  });

  testWidgets('전공 목록을 못 읽으면 알리고, 다시 시도하면 나온다', (tester) async {
    final repository = await pumpSeedApp(tester, failMajors: true);
    await openProfileForm(tester);
    expect(find.textContaining('전공 목록을 불러오지 못했어요'), findsOneWidget);

    repository.failMajors = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(profileField('전공'), findsOneWidget);
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpSeedApp(tester, width: 320);
    await openProfileForm(tester);
    expect(tester.takeException(), isNull);
  });

  group('숫자 칸의 "확인" 막대', () {
    /// 키보드가 올라온 아이폰 크기의 화면에서 [label] 칸을 고른다
    Future<void> focusField(WidgetTester tester, String label) async {
      await pumpSeedApp(tester);
      tester.view.physicalSize = const Size(390, 844);
      await openProfileForm(tester);
      await tester.ensureVisible(profileField(label));
      await tester.tap(profileField(label));
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300); // 키보드
      await tester.pumpAndSettle();
    }

    testWidgets('키보드 바로 위에 뜨고, 고른 칸을 가리지 않고, 누르면 닫힌다', (tester) async {
      for (final label in _optional) {
        await focusField(tester, label);
        final button = find.widgetWithText(TextButton, '확인');
        final bar = tester.getRect(button);
        expect(bar.bottom, 844 - 300, reason: label);
        expect(bar.height, 44);
        expect(bar.right, 390);
        expect(
          tester.getRect(
            find.byType(EditableText).at(_optional.indexOf(label)),
          ),
          isA<Rect>().having((r) => r.bottom, '칸 아래쪽', lessThan(bar.top)),
          reason: label,
        );

        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(button, findsNothing);
        expect(tester.testTextInput.isVisible, isFalse);
        await tester.pumpWidget(const SizedBox());
        tester.view.resetViewInsets();
      }
    });

    testWidgets('폼을 아래로 끌어도 키보드가 닫힌다', (tester) async {
      await focusField(tester, 'TOEFL iBT');
      expect(find.text('확인'), findsOneWidget);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, 120),
      );
      await tester.pumpAndSettle();
      expect(find.text('확인'), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });
}
