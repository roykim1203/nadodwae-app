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

  testWidgets('데모 모드 앱: 서버 없이 목록이 보인다', (tester) async {
    await tester.pumpWidget(AppRoot(repository: MemoryNoticeRepository()));
    await tester.pumpAndSettle();

    expect(find.text('2027학년도 1학기 AI융합심화전공 신청 안내'), findsOneWidget);
  });
}
