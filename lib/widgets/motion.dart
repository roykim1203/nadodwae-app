// 움직임 도우미 — 기기의 '동작 줄이기(Reduce Motion)'를 존중한다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/settings_view_model.dart';

/// 기기 설정(MediaQuery.disableAnimations) 또는 앱 설정의 "움직임 줄이기"가 켜져 있으면 true
bool reduceMotion(BuildContext context) {
  return MediaQuery.disableAnimationsOf(context) ||
      context.read<SettingsViewModel>().forceReduceMotion;
}

/// 화면 이동 라우트. 움직임 줄이기면 전환 시간이 0 → Hero도 날아가지 않고 바로 바뀐다.
PageRoute<T> motionRoute<T>(BuildContext context, Widget page) {
  final reduce = reduceMotion(context);
  final duration = reduce ? Duration.zero : const Duration(milliseconds: 350);
  return _FadeRoute<T>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class _FadeRoute<T> extends PageRouteBuilder<T> {
  _FadeRoute({
    required super.pageBuilder,
    required super.transitionsBuilder,
    required super.transitionDuration,
    required super.reverseTransitionDuration,
  });

  /// 이 화면을 연 뒤에 움직임 줄이기를 켰을 수 있어서, 닫을 때 한 번 더 확인한다
  @override
  bool didPop(T? result) {
    if (reduceMotion(navigator!.context)) {
      controller?.reverseDuration = Duration.zero;
    }
    return super.didPop(result);
  }
}
