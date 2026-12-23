// 화면 5 — 받은 알림: 공지 화면의 종에서 연다. 놓치면 안 되는 것만 모아 본다.
//   ① 마감 7일 이내 · 지원 예정  ② 새 공지 · 판정 바뀜(최신이 위)  ③ 알림이 어디까지 오는지 안내
// (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../logic/alerts.dart';
import '../logic/deadline.dart';
import '../logic/judge.dart';
import '../models/notice.dart';
import '../theme.dart';
import '../viewmodels/alert_view_model.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/plan_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/reminder_view_model.dart';
import '../viewmodels/settings_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import '../widgets/band_card.dart';
import '../widgets/dashed_box.dart';
import '../widgets/dday_box.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/navy_status_bar.dart';
import '../widgets/notice_card.dart';
import '../widgets/verdict_pill.dart';
import 'notice_detail_screen.dart';

/// StatefulWidget: 어떤 알림이 방금까지 읽지 않은 것이었는지 이 화면에서만 기억한다
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  /// 이 화면을 보면서 읽은 알림. 종의 숫자는 바로 사라져도 "읽지 않음" 표시는 닫을 때까지 남긴다
  final _fresh = <int>{};

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AlertViewModel>();
    final noticeVm = context.watch<NoticeViewModel>();
    final planVm = context.watch<PlanViewModel>();
    final profile = context.watch<ProfileViewModel>().profile;

    // 이 화면이 실제로 보일 때만 읽은 것으로 한다 (상세가 위에 덮여 있을 때는 아니다)
    final unread = vm.unread;
    if (unread.isNotEmpty && (ModalRoute.isCurrentOf(context) ?? true)) {
      _fresh.addAll(unread);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) vm.markAllRead();
      });
    }

    final soon = dueSoon([
      for (final n in noticeVm.notices)
        if (planVm.contains(n.id)) noticeVm.dueOf(n),
    ]);
    // 못 읽었는데 마감이 없는 것처럼 보이지 않게 한다
    final plansUnknown = planVm.plans == null || noticeVm.notices.isEmpty;

    return NavyStatusBar(
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            TitleBand(
              top: const _TopRow(),
              title: '받은 알림',
              subtitle: '앱이 켜져 있는 동안 $_every마다 새 공지를 확인해요',
            ),
            if (soon.isNotEmpty || plansUnknown)
              const _SectionTitle('마감 7일 이내 · 지원 예정'),
            if (plansUnknown)
              _PlansUnknown(
                onRetry: () {
                  planVm.load();
                  noticeVm.load();
                },
              ),
            for (final due in soon)
              _DueCard(
                due,
                profile == null
                    ? null
                    : noticeVm.judgementOf(due.notice, profile).verdict,
              ),
            const _SectionTitle('새 공지 · 판정 바뀜'),
            if (vm.alerts.isEmpty || profile == null)
              const _Empty()
            else
              for (final alert in vm.alerts)
                _AlertCard(
                  alert,
                  judgement: noticeVm.judgementOf(alert.notice, profile),
                  time: timeAgo(alert.at, noticeVm.now),
                  unread: _fresh.contains(alert.no),
                ),
            const _OffNotice(),
          ],
        ),
      ),
    );
  }
}

/// 확인 주기를 읽기 쉬운 말로 (300 → 5분, 10 → 10초)
const _every = pollSeconds % 60 == 0
    ? '${pollSeconds ~/ 60}분'
    : '$pollSeconds초';

void _open(BuildContext context, Notice notice) => Navigator.of(
  context,
).push(motionRoute(context, NoticeDetailScreen(notice: notice)));

/// 띠 맨 위: 왼쪽 뒤로, 오른쪽 설정 탭으로
class _TopRow extends StatelessWidget {
  const _TopRow();

  @override
  Widget build(BuildContext context) {
    final onNavy = Theme.of(context).colorScheme.onPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: '뒤로',
            color: onNavy,
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Expanded(
            child: ExcludeSemantics(
              child: Text(
                '공지 목록',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.sky,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '알림 설정',
            color: onNavy,
            icon: const Icon(Icons.tune),
            onPressed: () {
              // 받은 알림을 닫고, 알림 설정이 맨 위에 있는 설정 탭을 보여 준다
              context.read<TabViewModel>().goTop(HomeTab.settings);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }
}

/// 눌러서 상세로 가는 카드의 공통 모양
class _Card extends StatelessWidget {
  const _Card({required this.onTap, required this.child, this.unread = false});

  final VoidCallback onTap;
  final bool unread;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Material(
        color: unread
            ? AppColors.unreadBg
            : Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          side: BorderSide(
            color: unread ? AppColors.unreadLine : AppColors.line,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    );
  }
}

/// ① 담아 둔 공지 중 마감이 7일 안인 것
class _DueCard extends StatelessWidget {
  const _DueCard(this.due, this.verdict);

  final Due due;
  final Verdict? verdict; // 내 조건을 아직 못 읽었으면 null

  @override
  Widget build(BuildContext context) {
    final period = context.read<NoticeViewModel>().periodTextOf(due.notice);
    return _Card(
      onTap: () => _open(context, due.notice),
      child: Row(
        children: [
          DdayBox(due.daysLeft, verdict),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KeepText(
                  due.notice.titleOrPlaceholder,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  period,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward, size: 18, color: AppColors.navy),
        ],
      ),
    );
  }
}

class _PlansUnknown extends StatelessWidget {
  const _PlansUnknown({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const Expanded(
            child: KeepText(
              '지원 예정을 읽지 못해서 마감을 확인할 수 없어요',
              style: TextStyle(fontSize: 13, color: AppColors.body),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('다시 시도')),
        ],
      ),
    );
  }
}

/// ② 새 공지 또는 판정 바뀜 하나
class _AlertCard extends StatelessWidget {
  const _AlertCard(
    this.alert, {
    required this.judgement,
    required this.time,
    required this.unread,
  });

  final NoticeAlert alert;
  final Judgement judgement; // 지금 내 조건으로 본 판정
  final String time;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    return _Card(
      unread: unread,
      onTap: () => _open(context, alert.notice),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    NoticePill(
                      alert.kind.label,
                      tone: alert.kind == AlertKind.arrival
                          ? PillTone.fresh
                          : PillTone.warn,
                    ),
                    if (unread)
                      const Text(
                        '읽지 않음',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(time, style: small),
            ],
          ),
          const SizedBox(height: 8),
          KeepText(
            alert.notice.titleOrPlaceholder,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (alert.from case final from?)
                Text(
                  '${from.label} →',
                  semanticsLabel: '${from.label}에서 바뀜',
                  style: small.copyWith(fontWeight: FontWeight.w600),
                ),
              VerdictPill(judgement.verdict),
              Text(judgement.shownReason, style: small),
            ],
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: DashedBox(
        color: AppColors.dashLine,
        background: Theme.of(context).colorScheme.surface,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '아직 받은 알림이 없어요',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: 4),
            KeepText(
              '새 공지가 오거나, 내 조건을 바꿔 판정이 달라지면 여기에 모여요.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppColors.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ③ 이 앱의 알림이 어디까지인지 솔직하게 알린다
class _OffNotice extends StatelessWidget {
  const _OffNotice();

  @override
  Widget build(BuildContext context) {
    final supported = context.watch<ReminderViewModel>().supported;
    final on = context.watch<SettingsViewModel>().alerts.deadlineAlert;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: AppColors.bgSoft,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeepText(
            supported ? deadlineAlertsWhenClosed : deadlineAlertsIphoneOnly,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          KeepText(
            [
              if (supported && !on) '설정에서 ‘마감 알림 받기’를 켜 주세요.',
              appOnlyAlerts,
              '받은 알림은 앱을 다시 켜면 비워져요.',
            ].join(' '),
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.body,
            ),
          ),
        ],
      ),
    );
  }
}
