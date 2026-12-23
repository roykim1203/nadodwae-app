// 상태 표시줄(시계 · 배터리) 자리를 늘 남색으로 덮는다. 모든 화면이 이 위젯 하나를 쓴다.
// 덮지 않으면 아래로 내릴 때 글자가 시계 뒤로 지나가고, 흰 카드 위에서 흰 시계가 보이지 않는다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

class NavyStatusBar extends StatelessWidget {
  const NavyStatusBar({super.key, required this.child});

  final Widget child; // 화면 전체 (Scaffold)

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 위라 시계 글자를 밝게
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            // 아이폰은 시계를 누르면 맨 위로 올라간다. 그 동작을 막지 않는다
            child: const IgnorePointer(
              child: ColoredBox(color: AppColors.navy),
            ),
          ),
        ],
      ),
    );
  }
}
