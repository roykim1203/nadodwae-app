// 화면 4 — 지원 예정: 담아 둔 공지를 마감 가까운 순으로. GET /plans, 빼기는 DELETE /plans/{id}
// (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/deadline.dart';
import '../models/notice.dart';
import '../models/profile.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/plan_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import '../widgets/band_card.dart';
import '../widgets/dashed_box.dart';
import '../widgets/dday_box.dart';
import '../widgets/motion.dart';
import '../widgets/plan_toggle.dart';
import '../widgets/state_views.dart';
import '../widgets/verdict_pill.dart';
import 'notice_detail_screen.dart';

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final noticeVm = context.watch<NoticeViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    final planVm = context.watch<PlanViewModel>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 띠 위라 상태 표시줄 글자를 밝게
      child: Scaffold(
        body: FutureBuilder<List<Notice>>(
          future: noticeVm.noticesFuture,
          builder: (context, snapshot) {
            final planned = [
              for (final n in snapshot.data ?? const <Notice>[])
                if (planVm.contains(n.id)) noticeVm.dueOf(n),
            ];
            final profile = profileVm.profile;
            final error = snapshot.error ?? profileVm.error ?? planVm.error;
            final loading =
                snapshot.connectionState != ConnectionState.done ||
                planVm.plans == null ||
                profile == null;

            Widget fill(Widget child) =>
                SliverFillRemaining(hasScrollBody: false, child: child);

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: TitleBand(
                    pill: '마감 가까운 순',
                    title: '지원 예정',
                    subtitle: planned.isEmpty
                        ? '지원할 공지를 담아 두는 곳이에요'
                        : '${planned.length}건 · 마감이 7일 안이면 노란색이에요',
                  ),
                ),
                // 4상태: ① 오류 ② 로딩 ③ 빈 ④ 데이터
                if (error != null)
                  fill(
                    ErrorView(
                      message: '$error',
                      onRetry: () {
                        noticeVm.load();
                        profileVm.load();
                        planVm.load();
                      },
                    ),
                  )
                else if (loading)
                  fill(const LoadingView())
                else if (planned.isEmpty)
                  const SliverToBoxAdapter(child: _Empty())
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList.separated(
                      itemCount: planned.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) =>
                          _PlanCard(sortByDeadline(planned)[i], profile),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 담아 둔 공지 한 건: D-day 상자 · 제목 · 판정 · 신청 기간 · 준비 · 빼기
class _PlanCard extends StatelessWidget {
  const _PlanCard(this.due, this.profile);

  final Due due;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticeViewModel>();
    final notice = due.notice;
    final detail = vm.detailOf(notice);
    final period = detail?.period ?? '';
    final how = detail?.how ?? '';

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
              DdayBox(due.daysLeft),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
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
                        VerdictPill(vm.judgementOf(notice, profile).verdict),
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
                    Text(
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

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
      child: DashedBox(
        color: AppColors.sheetHandle,
        background: Theme.of(context).colorScheme.surface,
        child: Column(
          children: [
            const SizedBox(height: 12),
            const Text(
              '담아 둔 공지가 없어요',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '공지 상세에서 ‘지원 예정에 담기’를 눌러 보세요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.body),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => context.read<TabViewModel>().go(HomeTab.notices),
              child: const Text('공지 보러 가기'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
