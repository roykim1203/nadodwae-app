// 공지 카드 — 목록에서 공지 한 건을 보여 준다. (모양 기준: docs/design.md 5절 "공지 카드")
// 판정 배지 · 판정 이유 · 마감 D-day는 다음 단계에서 이 카드에 붙인다.
import 'package:flutter/material.dart';

import '../models/notice.dart';
import '../theme.dart';

class NoticeCard extends StatelessWidget {
  const NoticeCard(this.notice, {super.key, required this.onTap});

  final Notice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 카드 전체가 버튼 하나다. 화면 낭독기는 제목부터 한 번에 읽는다
    return Semantics(
      button: true,
      label: [
        notice.titleOrPlaceholder,
        notice.category,
        notice.majors,
        notice.date,
      ].where((s) => s.isNotEmpty).join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias, // 누른 자국이 둥근 모서리 밖으로 나가지 않게
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1줄: 분류 · 전공 알약 (글자를 키우면 다음 줄로 넘어간다)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      notice.category,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate,
                      ),
                    ),
                    if (notice.majors.isNotEmpty) _MajorPill(notice.majors),
                  ],
                ),
                const SizedBox(height: 8),
                // 2줄: 제목 (최대 2줄)
                NoticeTitleHero(
                  notice,
                  child: Text(
                    notice.titleOrPlaceholder,
                    style: NoticeTitleHero.cardStyle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 10),
                // 4줄: 날짜 · 화살표 (3줄 판정 이유는 다음 단계)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notice.date,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: AppColors.navy,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 전공 공지에만 붙는 알약 (예: 바이오생활공학)
class _MajorPill extends StatelessWidget {
  const _MajorPill(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const ShapeDecoration(
        color: AppColors.bgSoft,
        shape: StadiumBorder(),
      ),
      child: Text(
        name,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.slate,
        ),
      ),
    );
  }
}

/// 목록 카드의 제목이 상세 화면 제목으로 이어지는 Hero.
/// 왜 움직이나: 목록에서 누른 그 공지가 이 화면이 됐다는 맥락을 잇는다.
/// (움직임 줄이기면 motionRoute의 전환 시간이 0이라 날아가지 않고 바로 바뀐다)
class NoticeTitleHero extends StatelessWidget {
  const NoticeTitleHero(this.notice, {super.key, required this.child});

  final Notice notice;
  final Widget child;

  static const cardStyle = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.4,
  );

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'notice-title-${notice.id}',
      // 두 화면의 글자 크기가 달라서, 날아가는 동안은 작은 쪽(카드 글자)으로 그려 잘리지 않게 한다
      flightShuttleBuilder: (_, _, _, _, _) => Material(
        type: MaterialType.transparency,
        child: Text(
          notice.titleOrPlaceholder,
          style: cardStyle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      child: child,
    );
  }
}
