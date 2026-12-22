// 데모 모드(서버 없음) 테스트 — 메모리 Repository가 시드와 같은 공지 6건을 주는지 확인한다.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('메모리 Repository: 공지 6건, 번호가 겹치지 않고 빈 칸이 없다', () async {
    final notices = await MemoryNoticeRepository().fetchNotices();
    expect(notices.map((n) => n.id).toSet(), {
      2265, 2264, 2261, 2258, 2253, 2250, //
    });
    for (final n in notices) {
      expect([n.title, n.category, n.date, n.link], everyElement(isNotEmpty));
    }
  });

  test('메모리 Repository: 조건을 정리한 공지는 모두 목록에 있고, 전공은 5개다', () async {
    final repo = MemoryNoticeRepository();
    final ids = (await repo.fetchNotices()).map((n) => n.id).toSet();
    final details = await repo.fetchDetails();
    final conditions = await repo.fetchConditions();
    expect(details.map((d) => d.id).toSet(), ids);
    expect(ids, containsAll({for (final c in conditions) c.noticeId}));
    expect(await repo.fetchMajors(), hasLength(5));
    expect((await repo.fetchProfile()).major, '응용정보공학');
  });

  testWidgets('데모 모드 앱: 서버 없이 목록이 보인다', (tester) async {
    await tester.pumpWidget(AppRoot(repository: MemoryNoticeRepository()));
    await tester.pumpAndSettle();

    expect(find.text('2027학년도 1학기 AI융합심화전공 신청 안내'), findsOneWidget);
  });
}
