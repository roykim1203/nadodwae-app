// 움직임 도우미 — 기기의 '동작 줄이기(Reduce Motion)'를 존중한다.
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../viewmodels/settings_view_model.dart';

/// 기기 설정(MediaQuery.disableAnimations) 또는 설정 탭의 "움직임 줄이기"가 켜져 있으면 true
bool reduceMotion(BuildContext context) {
  return MediaQuery.disableAnimationsOf(context) ||
      context.read<SettingsViewModel>().forceReduceMotion;
}

/// 위로 쌓이는 화면(상세 · 받은 알림)을 여는 라우트. 오른쪽에서 밀려 들어오고,
/// 왼쪽 끝에서 오른쪽으로 밀면 뒤로 간다(아이폰 방식).
/// 왜 움직이나: 목록에서 한 단계 들어왔다는 것과 되돌아갈 방향을 알린다.
PageRoute<T> motionRoute<T>(BuildContext context, Widget page) =>
    _SlideRoute<T>(reduce: reduceMotion(context), builder: (_) => page);

class _SlideRoute<T> extends CupertinoPageRoute<T> {
  _SlideRoute({required this.reduce, required super.builder});

  final bool reduce;

  /// 움직임 줄이기면 전환 시간이 0이라 바로 바뀐다
  @override
  Duration get transitionDuration =>
      reduce ? Duration.zero : super.transitionDuration;

  /// 이 화면을 연 뒤에 움직임 줄이기를 켰을 수 있어서, 닫을 때 한 번 더 확인한다
  @override
  bool didPop(T? result) {
    if (reduceMotion(navigator!.context)) {
      controller?.reverseDuration = Duration.zero;
    }
    return super.didPop(result);
  }
}
