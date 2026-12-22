// 아래 탭 상태 — 저장 뒤 공지 탭으로 돌아가기처럼, 다른 화면에서도 탭을 옮길 수 있게 한 곳에 둔다.
import 'package:flutter/foundation.dart';

/// 아래 탭 3개 (왼쪽부터)
enum HomeTab { notices, plans, profile }

class TabViewModel extends ChangeNotifier {
  HomeTab _current = HomeTab.notices;
  HomeTab get current => _current;

  void go(HomeTab tab) {
    if (tab == _current) return;
    _current = tab;
    notifyListeners();
  }
}
