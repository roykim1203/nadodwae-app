// 아래 탭 상태 — 저장 뒤 공지 탭으로 돌아가기처럼, 다른 화면에서도 탭을 옮길 수 있게 한 곳에 둔다.
import 'package:flutter/widgets.dart';

/// 아래 탭 4개 (왼쪽부터)
enum HomeTab { notices, schedule, profile, settings }

class TabViewModel extends ChangeNotifier {
  /// 탭마다 스크롤을 따로 둔다. 하나를 같이 쓰면 아이폰에서 상태 표시줄을 눌렀을 때
  /// 네 화면이 다 맨 위로 간다
  final scrolls = {for (final t in HomeTab.values) t: ScrollController()};

  HomeTab _current = HomeTab.notices;
  HomeTab get current => _current;

  void go(HomeTab tab) {
    if (tab == _current) return;
    _current = tab;
    notifyListeners();
  }

  /// 탭을 옮기고 맨 위를 보여 준다 (방금 뜬 배너가 스크롤에 가려지지 않게)
  void goTop(HomeTab tab) {
    go(tab);
    final scroll = scrolls[tab]!;
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  void dispose() {
    for (final s in scrolls.values) {
      s.dispose();
    }
    super.dispose();
  }
}
