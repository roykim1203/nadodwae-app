// 화면 4 — 일정(탭): 위에 한 달 달력, 아래에 고른 날의 마감 · 일정과 다가오는 것.
// 담아 둔 공지는 오른쪽 위 책갈피에서 모아 본다(plans_screen.dart).
// 달력에는 마감일과 공지에 적힌 일정(결과 발표 · 성적 확인 등)을 넣는다. 묶고 거르는 규칙은 logic/calendar.dart에 있다. (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/calendar.dart';
import '../models/notice.dart';
import '../models/period.dart';
import '../models/profile.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/plan_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../widgets/band_card.dart';
import '../widgets/deadline_card.dart';
import '../widgets/event_line.dart';
import '../widgets/keep_words.dart';
import '../widgets/month_calendar.dart';
import '../widgets/motion.dart';
import '../widgets/navy_status_bar.dart';
import '../widgets/state_views.dart';
import 'plans_screen.dart';

/// StatefulWidget: 보고 있는 달 · 고른 날 · 스위치 두 개를 기억한다
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime? _month; // null = 오늘이 있는 달
  DateTime? _picked; // null = 오늘
  bool _hideBlocked = true;
  bool _plannedOnly = false;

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

            Widget fill(Widget child) =>
                SliverFillRemaining(hasScrollBody: false, child: child);

            return CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(
                  child: TitleBand(
                    pill: '마감 · 일정 달력',
                    action: _Bookmark(),
                    title: '일정',
                    subtitle: '공지 마감과 일정을 날짜로 보고, 담은 공지를 챙겨요',
                  ),
                ),
                // 4상태: ① 오류 ② 로딩 ③ 빈(칸마다 안내) ④ 데이터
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
                else
                  SliverList.list(
                    children: _content(
                      snapshot.data ?? const [],
                      noticeVm,
                      planVm,
                      profile,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _content(
    List<Notice> notices,
    NoticeViewModel vm,
    PlanViewModel planVm,
    Profile profile,
  ) {
    final now = vm.now;
    final today = DateTime(now.year, now.month, now.day);
    final picked = _picked ?? today;
    final all = <DayItem>[
      for (final n in notices)
        if (vm.deadlineOf(n) case final day?)
          (
            due: vm.dueOf(n),
            day: day,
            planned: planVm.contains(n.id),
            blocked: vm.judgementOf(n, profile).verdict.isBlocked,
          ),
    ];
    final shown = visibleItems(
      all,
      hideBlocked: _hideBlocked,
      plannedOnly: _plannedOnly,
    );
    final allEvents = <EventItem>[
      for (final n in notices)
        for (final d in n.dates)
          if (DateTime.tryParse(d.date) case final day?)
            (
              notice: n,
              day: day,
              label: d.label,
              planned: planVm.contains(n.id),
              blocked: eventBlocked(vm.judgementOf(n, profile).verdict),
            ),
    ];
    final shownEvents = visibleEvents(
      allEvents,
      hideBlocked: _hideBlocked,
      plannedOnly: _plannedOnly,
    );
    final days = groupByDay(shown);
    final events = groupEvents(shownEvents);
    final ofDay = days[picked] ?? const <DayItem>[];
    final eventsOfDay = events[picked] ?? const <EventItem>[];
    // 오늘 아무것도 없으면 가까운 것을 대신 보여 준다
    final nothingToday =
        picked == today && ofDay.isEmpty && eventsOfDay.isEmpty;
    final next = nothingToday ? upcoming(shown) : const <DayItem>[];
    final nextEvents = nothingToday
        ? upcomingEvents(shownEvents, today)
        : const <EventItem>[];
    // 스위치 때문에 이 날에서 빠진 공지. 마감이 없는 날로 잘못 알지 않게 적는다
    final hidden = all.where((i) => i.day == picked).length - ofDay.length;
    final hiddenEvents =
        allEvents.where((e) => e.day == picked).length - eventsOfDay.length;

    final dayName = picked == today ? '오늘' : dayText(picked);
    return [
      _switches(),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: MonthCalendar(
          month: _month ?? today,
          today: today,
          selected: picked,
          days: days,
          events: events,
          onPick: (day) => setState(() => _picked = day),
          onMonth: (month) => setState(() => _month = month),
          onToday: () => setState(() => _month = _picked = null),
        ),
      ),
      _Heading(
        ofDay.isEmpty ? '$dayName 마감은 없어요' : '$dayName 마감 ${ofDay.length}건',
      ),
      for (final item in ofDay) DeadlineCard(item, profile),
      if (hidden > 0)
        _Note(
          _plannedOnly
              ? '담지 않은 공지 $hidden건은 뺐어요'
              : '안 되는 공지(미해당 · 마감 · 다른 전공) $hidden건은 뺐어요',
        ),
      if (eventsOfDay.isNotEmpty) ...[
        _Heading('$dayName 일정 ${eventsOfDay.length}건'),
        for (final e in eventsOfDay) EventLine(e),
      ],
      if (hiddenEvents > 0)
        _Note(
          _plannedOnly
              ? '담지 않은 공지의 일정 $hiddenEvents건은 뺐어요'
              : '안 되는 공지(미해당 · 다른 전공)의 일정 $hiddenEvents건은 뺐어요',
        ),
      if (next.isNotEmpty) ...[
        const _Heading('다가오는 마감'),
        for (final item in next) DeadlineCard(item, profile),
      ],
      if (nextEvents.isNotEmpty) ...[
        const _Heading('다가오는 일정'),
        for (final e in nextEvents) EventLine(e),
      ],
      const SizedBox(height: 16),
    ];
  }

  Widget _switches() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Wrap(
        spacing: 12,
        children: [
          _LabeledSwitch(
            '안 되는 공지 빼기',
            value: _hideBlocked,
            onChanged: (v) => setState(() => _hideBlocked = v),
          ),
          _LabeledSwitch(
            '담은 것만',
            value: _plannedOnly,
            onChanged: (v) => setState(() => _plannedOnly = v),
          ),
        ],
      ),
    );
  }
}

/// 글자를 눌러도 바뀌는 작은 스위치
class _LabeledSwitch extends StatelessWidget {
  const _LabeledSwitch(
    this.label, {
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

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
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: KeepText(
        text,
        style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
      ),
    );
  }
}

/// 책갈피: 담은 공지 수를 보여 주고, 누르면 지원 예정이 위로 쌓인다
class _Bookmark extends StatelessWidget {
  const _Bookmark();

  @override
  Widget build(BuildContext context) {
    final planVm = context.watch<PlanViewModel>();
    // 목록에 있는 공지만 센다. 지원 예정 화면에 보이는 수와 같게
    final count = context
        .watch<NoticeViewModel>()
        .notices
        .where((n) => planVm.contains(n.id))
        .length;
    return BandButton(
      tooltip: count == 0 ? '지원 예정' : '지원 예정, $count건',
      icon: count == 0 ? Icons.bookmark_border : Icons.bookmark,
      count: count,
      onPressed: () =>
          Navigator.of(context).push(motionRoute(context, const PlansScreen())),
    );
  }
}
