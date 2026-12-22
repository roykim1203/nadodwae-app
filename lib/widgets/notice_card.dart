// 공지 카드 — 목록에서 공지 한 건을 보여 준다. (모양 기준: docs/design.md 5절 "공지 카드")
import 'package:flutter/material.dart';

import '../logic/judge.dart';
import '../models/notice.dart';
import '../theme.dart';
import 'verdict_pill.dart';

class NoticeCard extends StatelessWidget {
  const NoticeCard(
    this.notice, {
    super.key,
    required this.judgement,
    this.dDay,
    this.badge,
    this.isNew = false,
    required this.onTap,
  });

  final Notice notice;
  final Judgement judgement;
  final DDay? dDay; // 신청 기간이 원문에 없으면 null
  final Widget? badge; // 기본 배지 대신 쓸 배지 (목록의 뒤집히는 배지)
  final bool isNew; // 앱을 켠 뒤에 처음 본 공지
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 마감된 공지는 배지가 이미 '마감'이라 D-day 자리를 비운다
    final due = judgement.verdict == Verdict.closed ? null : dDay;

    // 카드 전체가 버튼 하나다. 화면 낭독기는 제목, 판정 순서로 한 번에 읽는다
    return Semantics(
      button: true,
      label: [
        notice.titleOrPlaceholder,
        judgement.verdict.label,
        judgement.reason,
        due?.text ?? '',
        isNew ? '새 공지' : '',
        notice.category,
        notice.majors,
        notice.dateText,
      ].where((s) => s.isNotEmpty).join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          boxShadow: [
            if (isNew)
              const BoxShadow(color: AppColors.newRing, spreadRadius: 3),
          ],
        ),
        child: Material(
          color: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(16)),
            side: BorderSide(
              color: isNew ? AppColors.unreadLine : AppColors.line,
            ),
          ),
          clipBehavior: Clip.antiAlias, // 누른 자국이 둥근 모서리 밖으로 나가지 않게
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1줄: 분류 · 전공 알약(글자를 키우면 다음 줄로 넘어간다) · 오른쪽에 판정 배지
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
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
                            if (notice.majors.isNotEmpty)
                              NoticePill(notice.majors),
                            if (isNew)
                              const NoticePill('새 공지', tone: PillTone.strong),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      badge ?? VerdictPill(judgement.verdict),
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
                  const SizedBox(height: 6),
                  // 3줄: 판정 이유 (1줄)
                  Text(
                    judgement.reason,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  // 4줄: 날짜 · 마감 D-day · 화살표
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          children: [
                            Text(
                              notice.dateText,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.muted,
                              ),
                            ),
                            if (due != null)
                              Text(
                                due.text,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: due.urgent
                                      ? AppColors.checkText
                                      : AppColors.navy,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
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
      ),
    );
  }
}

/// 작은 알약의 색: 보통(전공) · 남색(새 공지) · 노란색(판정 바뀜)
enum PillTone { plain, strong, warn }

/// 카드 위의 작은 알약 (전공 이름 · "새 공지" · "판정 바뀜")
class NoticePill extends StatelessWidget {
  const NoticePill(this.text, {super.key, this.tone = PillTone.plain});

  final String text;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, color) = switch (tone) {
      PillTone.plain => (AppColors.bgSoft, AppColors.slate),
      PillTone.strong => (
        AppColors.navy,
        Theme.of(context).colorScheme.onPrimary,
      ),
      PillTone.warn => (AppColors.checkBg, AppColors.checkText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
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
      // 두 화면의 글자 크기가 달라서, 날아가는 동안은 작은 쪽(카드 글자)으로 그려 잘리지 않게 한다.
      // 색은 흰 카드 위의 진한 글자에서 남색 띠 위의 흰 글자로 이어지게 한다 (0 = 목록, 1 = 상세)
      flightShuttleBuilder: (_, animation, _, _, _) => Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) => Text(
            notice.titleOrPlaceholder,
            style: cardStyle.copyWith(
              color: Color.lerp(
                AppColors.text,
                Theme.of(context).colorScheme.onPrimary,
                animation.value,
              ),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      child: child,
    );
  }
}
