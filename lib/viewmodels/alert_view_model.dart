// 알림 상태 — 새 공지를 찾는 일은 NoticeViewModel이 하고, 여기서는 찾은 것을 배너로 알린다.
import 'package:flutter/foundation.dart';

import '../models/notice.dart';
import 'notice_view_model.dart';
import 'profile_view_model.dart';

class AlertViewModel extends ChangeNotifier {
  AlertViewModel(this._notices, this._profile) {
    _notices.addListener(_collect);
    _profile.addListener(_collect);
  }

  final NoticeViewModel _notices;
  final ProfileViewModel _profile;

  int _handled = 0; // NoticeViewModel.arrivals 중 여기까지 알렸다

  /// 배너에 띄울 새 공지 (한꺼번에 여러 건이면 최신이 앞). 비어 있으면 배너가 없다
  List<Notice> _banner = const [];
  List<Notice> get banner => _banner;

  /// 배너가 새로 뜰 때마다 달라지는 번호. 같은 공지가 또 와도 다시 내려오게 한다
  int get bannerNo => _handled;

  void closeBanner() {
    _banner = const [];
    notifyListeners();
  }

  void _collect() {
    final arrivals = _notices.arrivals;
    // 판정 배지를 같이 보여 주므로 내 조건을 읽은 뒤에 알린다 (읽으면 다시 불린다)
    if (_profile.profile == null || _handled == arrivals.length) return;
    _banner = arrivals.sublist(_handled);
    _handled = arrivals.length;
    notifyListeners();
  }

  @override
  void dispose() {
    _notices.removeListener(_collect);
    _profile.removeListener(_collect);
    super.dispose();
  }
}
