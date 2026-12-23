// 지원 예정 카드 — 책갈피에서 여는 지원 예정 화면(plans_screen.dart). 빼기는 DELETE /plans/{id} (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/deadline.dart';
import '../models/profile.dart';
import '../screens/notice_detail_screen.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import 'dday_box.dart';
import 'keep_words.dart';
import 'motion.dart';
import 'plan_toggle.dart';
import 'verdict_pill.dart';

/// 담아 둔 공지 한 건: D-day 상자 · 제목 · 판정 · 신청 기간 · 준비 · 빼기
class PlanCard extends StatelessWidget {
  const PlanCard(this.due, this.profile, {super.key});

  final Due due;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticeViewModel>();
    final notice = due.notice;
    final period = vm.periodTextOf(notice);
    final how = vm.detailOf(notice)?.how ?? '';
    final verdict = vm.judgementOf(notice, profile).verdict;

    return Material(
      color: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(motionRoute(context, NoticeDetailScreen(notice: notice))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DdayBox(due.daysLeft, verdict),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KeepText(
                      notice.titleOrPlaceholder,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        height: 1.42,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        VerdictPill(verdict),
                        Text(
                          period.isEmpty ? '신청 기간은 원문에서 확인' : period,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    KeepText(
                      '준비 · ${how.isEmpty ? '원문에서 확인' : how}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppColors.body,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '지원 예정에서 빼기',
                color: AppColors.muted,
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => togglePlan(context, notice),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
