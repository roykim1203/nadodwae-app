// 지원 예정 — 일정 화면의 책갈피에서 연다. 담아 둔 공지를 마감 가까운 순으로 모아 보고, 여기서 뺀다.
// (모양 기준: docs/design.md 5절 "책갈피와 지원 예정")
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/deadline.dart';
import '../models/notice.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/plan_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import '../widgets/band_card.dart';
import '../widgets/dashed_box.dart';
import '../widgets/keep_words.dart';
import '../widgets/navy_status_bar.dart';
import '../widgets/plan_card.dart';
import '../widgets/state_views.dart';

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final noticeVm = context.watch<NoticeViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    final planVm = context.watch<PlanViewModel>();

    return NavyStatusBar(
      child: Scaffold(
        body: FutureBuilder<List<Notice>>(
          future: noticeVm.noticesFuture,
          builder: (context, snapshot) {
            final profile = profileVm.profile;
            final error = snapshot.error ?? profileVm.error ?? planVm.error;
            final loading =
                snapshot.connectionState != ConnectionState.done ||
                planVm.plans == null ||
                profile == null;
            final planned = sortByDeadline([
              for (final n in snapshot.data ?? const <Notice>[])
                if (planVm.contains(n.id)) noticeVm.dueOf(n),
            ]);

            Widget fill(Widget child) =>
                SliverFillRemaining(hasScrollBody: false, child: child);

            return CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(
                  child: TitleBand(
                    top: _TopRow(),
                    title: '지원 예정',
                    subtitle: '담아 둔 공지를 마감 가까운 순으로 보여 줘요',
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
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
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverList.separated(
                      itemCount: planned.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => PlanCard(
                        planned[i],
                        profile,
                        key: ValueKey(planned[i].notice.id),
                      ),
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

/// 띠 맨 위: 일정으로 돌아가기
class _TopRow extends StatelessWidget {
  const _TopRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: '뒤로',
            color: Theme.of(context).colorScheme.onPrimary,
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const ExcludeSemantics(
            child: Text(
              '일정',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.sky,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 담아 둔 공지가 없을 때
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DashedBox(
        color: AppColors.dashLine,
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
            const KeepText(
              '공지 상세에서 ‘지원 예정에 담기’를 눌러 보세요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.body),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                context.read<TabViewModel>().go(HomeTab.notices);
                Navigator.of(context).pop();
              },
              child: const Text('공지 보러 가기'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
