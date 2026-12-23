// 남색 띠 아래쪽에 겹친 흰 카드 (공지 · 상세 · 내 조건 화면. 모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';

import '../theme.dart';
import 'keep_words.dart';

/// 남색 띠 안의 흰 알약 라벨 (예: GLC 학생용 · 내 조건 판정)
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

/// 남색 띠의 바탕. 아이폰에서 끝까지 당겨 내리면 상태 표시줄과 띠 사이에 흰 틈이 생기므로
/// 띠의 위쪽도 남색으로 이어 칠한다
class NavyBand extends StatelessWidget {
  const NavyBand({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.navy,
      boxShadow: [BoxShadow(color: AppColors.navy, offset: Offset(0, -120))],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

/// 띠 오른쪽 위의 버튼 (공지의 종 · 일정의 책갈피). [count]가 있으면 흰 원 안에 남색 숫자를 보인다.
/// 숫자는 그림이라, 화면 낭독기는 [tooltip]만 읽는다
class BandButton extends StatelessWidget {
  const BandButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.count,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final onNavy = Theme.of(context).colorScheme.onPrimary;
    return IconButton(
      tooltip: tooltip,
      color: onNavy,
      icon: ExcludeSemantics(
        child: Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          backgroundColor: onNavy,
          textColor: AppColors.navy,
          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
          child: Icon(icon),
        ),
      ),
      onPressed: onPressed,
    );
  }
}

/// 알약 라벨 · 큰 제목 · 부제가 있는 남색 띠 (일정 · 지원 예정 · 내 조건 · 설정 · 받은 알림)
class TitleBand extends StatelessWidget {
  const TitleBand({
    super.key,
    this.pill,
    this.top,
    this.action,
    required this.title,
    required this.subtitle,
  });

  final String? pill;
  final Widget? top; // 제목 위 버튼 줄 (뒤로 · 설정)
  final Widget? action; // 알약과 같은 줄 오른쪽 끝의 버튼 (일정의 책갈피)
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final pill = this.pill;
    return NavyBand(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ?top,
            // 공지 화면의 종과 같은 자리에 오게 여백을 맞춘다
            if (action case final action?)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: pill == null ? null : BandPill(pill),
                      ),
                    ),
                    action,
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                action != null
                    ? 0
                    : top != null
                    ? 4
                    : 20,
                20,
                20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (pill != null && action == null) ...[
                    BandPill(pill),
                    const SizedBox(height: 10),
                  ],
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        height: 1.2,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  KeepText(
                    subtitle,
                    style: const TextStyle(fontSize: 13, color: AppColors.sky),
                  ),
                ],
              ),
            ),
          ],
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
