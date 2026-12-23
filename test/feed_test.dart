// 최신 공지 받기 테스트(데모 모드) — 틀린 자료는 버리고, 저장한 자료로 열고, 껐다 켜도 새 번호만 새 공지로 안다.
import 'dart:convert';

import 'package:final_starter/config.dart';
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/logic/feed.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/widgets/new_notice_banner.dart';
import 'package:final_starter/widgets/notice_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

/// 공지 번호가 [ids]인 자료 한 벌
Map<String, Object?> _feed(List<int> ids, {int minute = 0}) => {
  'madeAt': DateTime.utc(2026, 12, 23, 1, minute).toIso8601String(),
  'notices': [
    for (final id in ids)
      {'id': id, 'title': '견본 공지 $id', 'date': '2026-12-22', 'category': '학사'},
  ],
  'details': [
    {'id': 1, 'openToAll': true},
  ],
  'conditions': [
    {'id': 1, 'noticeId': 2, 'field': 'gpa', 'min': 3, 'label': '평점 3.0 이상'},
  ],
  'majors': [
    {'id': 1, 'name': '국제통상'},
  ],
};

/// 자료를 주는 가짜 인터넷. 글자를 넣으면 그대로, null이면 연결이 안 된다
class _Web {
  Object? reply;
  final asked = <Uri>[];

  late final client = MockClient((request) async {
    asked.add(request.url);
    final body = reply;
    if (body == null) throw http.ClientException('연결 안 됨');
    return http.Response.bytes(
      utf8.encode(body is String ? body : jsonEncode(body)),
      200,
    );
  });
}

void main() {
  late _Web web;
  late FakeDevice phone;
  setUp(() {
    web = _Web();
    phone = FakeDevice();
  });

  /// 앱을 새로 켠 것과 같다
  MemoryNoticeRepository open() =>
      MemoryNoticeRepository(device: phone, client: web.client);
  Future<List<int>> ids(MemoryNoticeRepository repository) async => [
    for (final n in await repository.fetchNotices()) n.id,
  ];

  test('받은 자료를 쓰고, 주소 끝에 시각을 붙인다', () async {
    web.reply = _feed([1, 2, 3]);
    final repository = open();
    expect(repository.feedCheck!.state, FeedState.checking);
    await repository.refresh();
    expect(repository.feedCheck!.state, FeedState.latest);
    expect(await ids(repository), [1, 2, 3]);
    expect((await repository.fetchDetails()).single.openToAll, isTrue);
    expect((await repository.fetchConditions()).single.min, 3);
    expect((await repository.fetchMajors()).single.name, '국제통상');
    expect(web.asked.single.path, endsWith('feed.json'));
    expect(int.parse(web.asked.single.queryParameters['t']!), greaterThan(0));
    expect(
      feedUri(DateTime(2026, 12, 23)),
      isNot(feedUri(DateTime(2026, 12, 24))),
    );
  });

  test('비었거나 모양이 틀린 자료는 버리고, 확인했다고 하지 않는다', () async {
    final broken = <Object>[
      '',
      '<html>없는 주소</html>',
      '[]',
      _feed([]),
      {
        ..._feed([1]),
        'madeAt': '언젠가',
      },
      {
        ..._feed([1]),
        'conditions': null,
      },
      {
        ..._feed([1]),
        'details': [],
      },
      {
        ..._feed([1]),
        'notices': [
          {'id': 1, 'title': '날짜 없음'},
        ],
      },
      {
        ..._feed([1]),
        'notices': [
          ..._feed([1])['notices']! as List,
          {'title': '번호 없음', 'date': '2026-12-22'},
        ],
      },
    ];
    for (final reply in broken) {
      web.reply = reply;
      final repository = open();
      await repository.refresh();
      expect(repository.feedCheck!.state, FeedState.failed, reason: '$reply');
      expect(await ids(repository), hasLength(80), reason: '$reply');
      expect(phone.state, isNull, reason: '$reply');
    }
  });

  test('인터넷이 없으면 저장한 자료 → 앱에 들어 있는 자료 순으로 연다', () async {
    final first = open();
    await first.refresh();
    expect(first.feedCheck!.state, FeedState.offline);
    expect(await ids(first), hasLength(80)); // 저장한 것도 없다

    web.reply = _feed([1, 2]);
    await first.refresh();
    web.reply = null;
    final again = open();
    await again.refresh();
    expect(again.feedCheck!.state, FeedState.offline);
    expect(await ids(again), [1, 2]);
  });

  test('가진 것보다 예전에 만든 자료로는 바꾸지 않는다', () async {
    web.reply = _feed([1, 2], minute: 5);
    final repository = open();
    await repository.refresh();
    web.reply = _feed([1], minute: 1);
    await repository.refresh();
    expect(await ids(repository), [1, 2]);
  });

  test('공지와 내 조건을 따로 지킨다: 지워도 · 깨져도 다른 쪽은 남는다', () async {
    web.reply = _feed([1, 2]);
    final repository = open();
    await repository.refresh();
    await repository.saveSeen({1, 2});
    await repository.saveProfile(const Profile(major: '국제통상'));
    await repository.resetMine();
    final kept = jsonDecode(phone.state!) as Map;
    expect(kept.keys, ['feed', 'seen']); // 내 조건만 지웠다
    expect(await open().fetchSeen(), {1, 2});

    await repository.saveProfile(const Profile(major: '국제통상'));
    phone.state = jsonEncode({
      ...jsonDecode(phone.state!) as Map,
      'feed': {'notices': '깨짐'},
      'seen': ['글자'],
    });
    final after = open();
    expect((await after.fetchProfile()).major, '국제통상');
    expect(await after.fetchSeen(), isNull);
    expect(await ids(after), hasLength(80));
  });

  test('확인한 때와 못 한 까닭을 글자로 알린다', () {
    String text(FeedState s) =>
        feedCheckText((state: s, at: DateTime(2026, 12, 23, 9, 30)));
    expect(text(FeedState.latest), '12/23 09:30 확인');
    expect(text(FeedState.offline), '인터넷이 없어 저장된 공지를 보여 줘요');
    expect(text(FeedState.failed), isNot(contains('인터넷이 없어')));
    expect(text(FeedState.checking), isNot(contains('09:30')));
  });

  testWidgets('처음 설치하면 새 공지가 없고, 껐다 켠 뒤에는 처음 보는 번호만 새 공지다', (tester) async {
    longScreen(tester);
    Future<void> launch(int no) async {
      await tester.pumpWidget(AppRoot(key: ValueKey(no), repository: open()));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1)); // 전공 목록을 마저 읽게
      await tester.pumpAndSettle();
    }

    List<int> fresh() => [
      for (final c in tester.widgetList<NoticeCard>(find.byType(NoticeCard)))
        if (c.isNew) c.notice.id,
    ];

    web.reply = _feed([1, 2]);
    await launch(1);
    expect(find.byType(NoticeCard), findsNWidgets(2));
    expect(find.byType(NewNoticeBanner), findsNothing);
    expect(
      findTextContaining(RegExp(r'^\d+/\d+ \d\d:\d\d 확인$')),
      findsOneWidget,
    );

    web.reply = _feed([1, 2, 3], minute: 9);
    await launch(2);
    expect(find.byType(NewNoticeBanner), findsOneWidget);
    await tester.pump(NewNoticeBanner.stay); // 배너가 카드로 합쳐진다
    await tester.pumpAndSettle();
    expect(fresh(), [3]);
    expect(find.byTooltip('받은 알림, 읽지 않은 알림 1건'), findsOneWidget);

    await launch(3); // 이미 본 번호다
    expect(fresh(), isEmpty);
    expect(find.byType(NewNoticeBanner), findsNothing);

    // 켜 둔 동안에도 주기마다 받는다
    web.reply = _feed([1, 2, 3, 4], minute: 20);
    await tester.pump(const Duration(seconds: pollSeconds));
    await tester.pumpAndSettle();
    await tester.pump(NewNoticeBanner.stay);
    await tester.pumpAndSettle();
    expect(fresh(), [4]);
  });
}
