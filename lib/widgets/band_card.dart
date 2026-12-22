// 남색 띠 아래쪽에 겹친 흰 카드 (공지 · 상세 · 내 조건 화면. 모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';

import '../theme.dart';

/// 남색 띠 안의 흰 알약 라벨 (예: GLC 공지 · 내 조건 판정)
class BandPill extends StatelessWidget {
  const BandPill(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: Theme.of(context).colorScheme.surface,
        shape: const StadiumBorder(),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.slate,
        ),
      ),
    );
  }
}

/// 남색 띠 바로 아래에 둔다. 카드를 띠 밖으로 밀어내지 않고, 이 위젯이 카드 뒤쪽에
/// 띠의 남은 [overlap]만큼을 직접 칠한다. 그래서 카드 안의 버튼이 모두 눌리고,
/// 글자를 키워 카드가 길어져도 겹치는 높이는 그대로다.
class BandCard extends StatelessWidget {
  const BandCard({
    super.key,
    required this.overlap,
    required this.padding,
    required this.child,
  });

  final double overlap;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(12));
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 위로 1만큼 더 칠해 띠와 이 조각 사이에 가는 줄이 보이지 않게 한다
        Positioned(
          top: -1,
          left: 0,
          right: 0,
          height: overlap + 1,
          child: const ColoredBox(color: AppColors.navy),
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: const BoxDecoration(
            borderRadius: radius,
            boxShadow: AppColors.cardShadow,
          ),
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: radius,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ],
    );
  }
}
