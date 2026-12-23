// 데모 모드(서버 없음) 테스트 — 메모리 Repository가 시드와 같은 데이터를 주는지 확인한다.
// (시드와 글자까지 같은지는 node tool/make_demo_data.js --check로 본다)
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/notice.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  test('시드와 같은 공지 80건: 연세대 30 · GLC 20 · 전공 홈페이지 네 곳 30, 빈 칸이 없다', () async {
    final notices = await MemoryNoticeRepository().fetchNotices();
    int from(String source) => notices.where((n) => n.source == source).length;
    expect(notices, hasLength(80));
    expect([from('연세대'), from('GLC')], [30, 20]);
    expect(
      [from('응용정보공학'), from('문화미디어'), from('바이오생활공학'), from('국제통상')],
      [11, 9, 7, 3],
    );
    expect(notices.map((n) => n.id).toSet(), hasLength(80)); // 번호가 겹치지 않는다
    for (final n in notices) {
      expect([n.title, n.category, n.date, n.link], everyElement(isNotEmpty));
    }
  });

  test('조건은 정리한 공지에만 있고, 전공은 5개다', () async {
    final repo = MemoryNoticeRepository();
    final notices = await repo.fetchNotices();
    final ids = notices.map((n) => n.id).toSet();
    final details = (await repo.fetchDetails()).map((d) => d.id).toSet();
    final conditions = await repo.fetchConditions();
    expect(details, hasLength(39));
    expect(notices.expand((n) => n.summary), isNot(isEmpty));
    expect(notices.where((n) => n.summary.isEmpty), isEmpty); // 핵심 내용은 모두 있다
    int kinds(NoticeKind k) => notices.where((n) => n.kind == k).length;
    expect([for (final k in NoticeKind.values) kinds(k)], [59, 19, 2]);
    expect(ids, containsAll(details));
    expect(details, containsAll({for (final c in conditions) c.noticeId}));
    expect(await repo.fetchMajors(), hasLength(5));
    expect((await repo.fetchProfile()).major, '응용정보공학');
  });

  testWidgets('데모 모드 앱: 서버 없이 목록이 보인다', (tester) async {
    longScreen(tester);
    await tester.pumpWidget(AppRoot(repository: MemoryNoticeRepository()));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1)); // 숨은 내 조건 탭이 전공 목록을 마저 읽게

    // 오늘 날짜에 따라 판정과 순서가 달라지므로, 날짜와 상관없는 건수로 확인한다
    final shown = demoNotices.where((n) => !n.isHiring).length;
    expect(findText('$shown건'), findsOneWidget);
  });
}
