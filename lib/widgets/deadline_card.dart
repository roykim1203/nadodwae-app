// 마감 카드 — 달력에서 고른 날의 공지 한 건. 판정과 "담은 공지"를 글자로 적는다. (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/calendar.dart';
import '../logic/deadline.dart';
import '../models/period.dart';
import '../models/profile.dart';
import '../screens/notice_detail_screen.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import 'due_pill.dart';
import 'keep_words.dart';
import 'motion.dart';
import 'notice_card.dart';
import 'verdict_pill.dart';

class DeadlineCard extends StatelessWidget {
  const DeadlineCard(this.item, this.profile, {super.key});

  final DayItem item;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticeViewModel>();
    final (:notice, :daysLeft) = item.due;
    final left = daysLeft ?? 0;
    final isPast = left < 0;
    final verdict = vm.judgementOf(notice, profile).verdict;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(
            context,
          ).push(motionRoute(context, NoticeDetailScreen(notice: notice))),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VerdictPill(verdict),
                    if (item.planned)
                      const NoticePill('담은 공지', tone: PillTone.warn),
                    NoticePill(notice.source),
                  ],
                ),
                const SizedBox(height: 8),
                KeepText(
                  notice.titleOrPlaceholder,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    height: 1.4,
                    color: isPast ? AppColors.muted : AppColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${dayText(item.day)} 마감',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    DuePill(
                      isPast
                          ? '지났어요'
                          : left == 0
                          ? '오늘 마감'
                          : 'D-$left',
                      dueLevelOf(left, verdict),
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
