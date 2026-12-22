// 데모 모드(서버 없음) 테스트 — 메모리 Repository가 시드와 같은 공지 6건 + 데모에만 있는 1건을 주는지 확인한다.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  test('메모리 Repository: 시드 6건 + 데모에만 있는 2259, 빈 칸이 없다', () async {
    final notices = await MemoryNoticeRepository().fetchNotices();
    expect(notices, hasLength(7));
    expect(notices.last.id, demoOnlyNotice.id);
    expect(notices.map((n) => n.id).toSet().difference({2259}), {
      2265, 2264, 2261, 2258, 2253, 2250, //
    });
    for (final n in notices) {
      expect([n.title, n.category, n.date, n.link], everyElement(isNotEmpty));
    }
  });

  test('메모리 Repository: 데모에만 있는 1건을 빼면 모두 조건을 정리했고, 전공은 5개다', () async {
    final repo = MemoryNoticeRepository();
    final ids = (await repo.fetchNotices()).map((n) => n.id).toSet()
      ..remove(demoOnlyNotice.id);
    final details = await repo.fetchDetails();
    final conditions = await repo.fetchConditions();
    expect(details.map((d) => d.id).toSet(), ids);
    expect(ids, containsAll({for (final c in conditions) c.noticeId}));
    expect(await repo.fetchMajors(), hasLength(5));
    expect((await repo.fetchProfile()).major, '응용정보공학');
  });

  testWidgets('데모 모드 앱: 서버 없이 목록이 보인다', (tester) async {
    longScreen(tester);
    await tester.pumpWidget(AppRoot(repository: MemoryNoticeRepository()));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1)); // 숨은 내 조건 탭이 전공 목록을 마저 읽게

    expect(find.textContaining('라엘코리아 인턴채용공고'), findsOneWidget);
  });
}
