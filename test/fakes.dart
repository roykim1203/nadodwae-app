// 가짜 Repository와 가짜 기기 — 서버와 아이폰 없이 테스트하기 위해 메모리 목록으로 흉내 낸다.
import 'package:final_starter/data/device_bridge.dart';
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/data/notice_repository.dart';
import 'package:final_starter/logic/feed.dart';
import 'package:final_starter/logic/groups.dart';
import 'package:final_starter/logic/reminders.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/alert_settings.dart';
import 'package:final_starter/models/condition.dart';
import 'package:final_starter/models/detail.dart';
import 'package:final_starter/models/major.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/models/plan.dart';
import 'package:final_starter/models/profile.dart';
import 'package:final_starter/widgets/keep_words.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeNoticeRepository implements NoticeRepository {
  FakeNoticeRepository({
    List<Notice>? seed,
    this.details = const [],
    this.conditions = const [],
    this.profile = demoProfile,
    this.fail = false,
    this.failProfile = false,
    this.failSave = false,
    this.failMajors = false,
    this.failPlanWrite = false,
    this.savesOnPhone = false,
    List<int> planned = const [],
  }) : notices = [...?seed],
       plans = [for (final id in planned) Plan(id: id + 1, noticeId: id)];

  final List<Notice> notices;
  final List<Plan> plans; // 담긴 공지. 번호는 공지 번호 + 1로 붙인다
  final List<Detail> details;
  final List<Condition> conditions;
  Profile profile;
  bool fail; // true면 GET이 모두 실패한다 (오류 상태 테스트)
  final bool failProfile; // true면 내 조건만 실패한다
  final bool failSave; // true면 내 조건 저장만 실패한다
  bool failMajors; // true면 전공 목록만 실패한다
  bool failPlanWrite; // true면 지원 예정 담기 · 빼기만 실패한다
  int noticeFetches = 0; // 공지를 읽은 횟수
  AlertSettings settings = const AlertSettings();
  bool failSettings = false; // true면 알림 설정 저장만 실패한다

  @override
  final bool savesOnPhone;

  /// 최신 공지를 받는 흉내. 기다리게 하려면 Completer의 future를 넣는다
  Future<void> Function()? onRefresh;
  int refreshes = 0; // 최신 공지를 받으려 한 횟수
  Set<int>? seen; // 저장한 본 번호

  @override
  FeedCheck? feedCheck; // null이면 json-server처럼 확인한 때를 보이지 않는다

  @override
  Future<void> refresh() async {
    refreshes++;
    await onRefresh?.call();
  }

  @override
  Future<Set<int>?> fetchSeen() async => seen;

  @override
  Future<void> saveSeen(Set<int> ids) async => seen = ids;

  @override
  Future<void> resetMine() async {
    if (failSettings) throw Exception('가짜 지우기 오류');
    profile = demoProfile;
    settings = const AlertSettings();
    plans.clear();
  }

  Future<T> _reply<T>(T value) async {
    if (fail) throw Exception('가짜 서버 오류');
    return value;
  }

  @override
  Future<List<Notice>> fetchNotices() {
    noticeFetches++;
    return _reply(List.of(notices));
  }

  @override
  Future<List<Detail>> fetchDetails() => _reply(details);

  @override
  Future<List<Condition>> fetchConditions() => _reply(conditions);

  @override
  Future<List<Major>> fetchMajors() async {
    if (failMajors) throw Exception('가짜 전공 목록 오류');
    return _reply(demoMajors);
  }

  @override
  Future<Profile> fetchProfile() {
    if (failProfile) return Future.error(Exception('가짜 내 조건 오류'));
    return _reply(profile);
  }

  @override
  Future<Profile> saveProfile(Profile next) async {
    if (failSave) throw Exception('가짜 저장 오류');
    return profile = next;
  }

  @override
  Future<AlertSettings> fetchSettings() => _reply(settings);

  @override
  Future<AlertSettings> saveSettings(AlertSettings next) async {
    if (failSettings) throw Exception('가짜 설정 저장 오류');
    return settings = next;
  }

  @override
  Future<List<Plan>> fetchPlans() => _reply(List.of(plans));

  @override
  Future<Plan> addPlan(int noticeId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (failPlanWrite) throw Exception('가짜 담기 오류');
    final plan = Plan(id: noticeId + 1, noticeId: noticeId);
    plans.add(plan);
    return plan;
  }

  @override
  Future<void> removePlan(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (failPlanWrite) throw Exception('가짜 빼기 오류');
    plans.removeWhere((p) => p.id == id);
  }
}

/// 가짜 기기: 무엇을 부탁받았는지 적어 둔다. 테스트가 진짜 새 탭을 열지 않게도 한다
class FakeDevice implements DeviceBridge {
  FakeDevice({
    this.isIphone = true,
    this.canOpen = true,
    this.allowsAlerts = true,
  });

  @override
  final bool isIphone;
  final bool canOpen; // false면 원문을 열지 못하는 기기
  final opened = <String>[]; // 연 주소
  String? state; // 휴대폰에 저장한 글자
  bool allowsAlerts; // false면 알림 권한을 거절한 휴대폰
  final scheduled = <List<Reminder>>[]; // 예약을 맞출 때마다 하나씩
  int tests = 0; // 보낸 시연용 알림 수

  @override
  Future<bool> openUrl(String url) async {
    if (canOpen) opened.add(url);
    return canOpen;
  }

  @override
  Future<String?> loadState() async => state;

  @override
  Future<void> saveState(String? json) async => state = json;

  @override
  Future<bool> requestNotifications() async => allowsAlerts;

  @override
  Future<bool> schedule(List<Reminder> reminders) async {
    scheduled.add(reminders);
    return true;
  }

  @override
  Future<bool> testNotification(String title, String body) async {
    tests++;
    return true;
  }
}

/// 테스트용으로 지어낸 공지
const sampleNotices = [
  Notice(id: 1, title: '견본 장학 공지', category: '장학', date: '2026-12-10'),
  Notice(id: 2, title: '견본 학사 공지', category: '학사', date: '2026-12-15'),
];

/// 글자로 찾는다. 줄바꿈을 막으려고 끼운 보이지 않는 글자(keepWords)는 빼고 비교한다.
/// find.text는 끼운 글자 때문에 찾지 못하고, findsNothing이 늘 통과해 버릴 수 있어서 이것만 쓴다
Finder findText(String text) => _findBy((shown) => shown == text, text);
Finder findTextContaining(Pattern text) =>
    _findBy((shown) => shown.contains(text), '$text');

Finder _findBy(bool Function(String) matches, String text) =>
    find.byWidgetPredicate((w) {
      final shown = switch (w) {
        Text(:final data?) => data,
        Text(:final textSpan?) => textSpan.toPlainText(),
        EditableText(:final controller) => controller.text,
        _ => null,
      };
      return shown != null && matches(shown.replaceAll(wordJoiner, ''));
    }, description: '"$text"');

/// 내용이 모두 한 화면에 들어오게 화면을 길게 편다 (화면 밖은 찾을 수 없다)
void longScreen(WidgetTester tester, {double width = 390}) {
  tester.view.physicalSize = Size(width, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// 시드(데모 데이터)의 공지 한 건
Notice demoNotice(int id) => demoNotices.firstWhere((n) => n.id == id);

/// 화면 테스트에 쓰는 GLC 공지 6건. 80건을 다 그리면 무엇을 확인하는지 흐려져서 줄여 쓴다
final sixNotices = [
  for (final id in const [2265, 2264, 2261, 2258, 2253, 2250]) demoNotice(id),
];
bool _isSix(int id) => sixNotices.any((n) => n.id == id);

/// 시드의 GLC 공지 6건 · 조건으로 12월 21일의 목록을 연다. 쓴 가짜 Repository를 돌려준다
Future<FakeNoticeRepository> pumpSeedApp(
  WidgetTester tester, {
  List<Notice>? notices, // null이면 6건
  Profile profile = demoProfile,
  double width = 390,
  bool failSave = false,
  bool failMajors = false,
  List<int> planned = const [],
  DeviceBridge? device, // null이면 아이폰이 아닌 가짜 기기
  DateTime? today, // null이면 12월 21일
  bool folded = false, // true면 앱을 켠 그대로 "안 되는 공지"를 접어 둔다
}) async {
  final repository = FakeNoticeRepository(
    seed: notices ?? sixNotices,
    details: [
      for (final d in demoDetails)
        if (notices != null || _isSix(d.id)) d,
    ],
    conditions: [
      for (final c in demoConditions)
        if (notices != null || _isSix(c.noticeId)) c,
    ],
    profile: profile,
    failSave: failSave,
    failMajors: failMajors,
    planned: planned,
  );
  longScreen(tester, width: width);
  await tester.pumpWidget(
    AppRoot(
      repository: repository,
      today: today ?? DateTime(2026, 12, 21),
      device: device ?? FakeDevice(isIphone: false),
    ),
  );
  await tester.pumpAndSettle();
  if (!folded) await showBlocked(tester);
  return repository;
}

/// 접어 둔 "안 되는 공지 N건 보기"를 펼친다. 없으면 그대로 둔다
Future<void> showBlocked(WidgetTester tester) async {
  final button = findTextContaining(RegExp(r'^안 되는 공지 \d+건 보기$'));
  if (button.evaluate().isEmpty) return;
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// 목록의 "분류: …" 메뉴에서 고른다
Future<void> pickCategory(WidgetTester tester, String label) async {
  await tester.tap(findTextContaining('분류: '));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(PopupMenuItem<String>, label));
  await tester.pumpAndSettle();
}

/// 목록의 "정렬: …" 메뉴에서 고른다 (마감순 · 최신순)
Future<void> pickSort(WidgetTester tester, String label) async {
  await tester.tap(findTextContaining('정렬: '));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(PopupMenuItem<NoticeSort>, label));
  await tester.pumpAndSettle();
}

/// 목록의 판정 칩. 글자는 "모두" 또는 "지원 가능 6"처럼 건수까지
Finder groupChip(String label) => find.widgetWithText(ChoiceChip, label);

/// 6건 중 맨 위 공지의 제목
final demoFirstTitle = sixNotices.first.title;

/// 아래 탭을 누른다 (공지 · 일정 · 내 조건 · 설정)
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(NavigationDestination, label));
  await tester.pumpAndSettle();
}

/// 일정 화면의 책갈피를 눌러 지원 예정을 연다. [count]는 낭독기가 읽는 담은 공지 수
Future<void> openPlans(WidgetTester tester, {required int count}) async {
  await openTab(tester, '일정');
  await tester.tap(find.byTooltip(count == 0 ? '지원 예정' : '지원 예정, $count건'));
  await tester.pumpAndSettle();
}

Future<void> openProfileForm(WidgetTester tester) => openTab(tester, '내 조건');

/// 설정 탭의 시연 버튼 "새 공지 도착"을 누른다. 화면이 멈출 때까지 기다리지는 않는다
Future<void> tapDemoArrival(WidgetTester tester) async {
  await openTab(tester, '설정');
  await tester.ensureVisible(findText('새 공지 도착')); // 글자를 키우면 화면 밖에 있다
  await tester.pumpAndSettle();
  await tester.tap(findText('새 공지 도착'));
}

/// 내 조건의 칸 (라벨로 찾는다)
Finder profileField(String label) => find.byKey(Key('field-$label'));

/// "저장하고 다시 판정"을 누른다. 화면이 멈출 때까지 기다리지는 않는다
Future<void> tapSave(WidgetTester tester) => tester.tap(findText('저장하고 다시 판정'));
