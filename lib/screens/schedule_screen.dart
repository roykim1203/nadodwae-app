// 화면 4 — 일정(탭): 위에 한 달 달력, 아래에 고른 날의 마감 · 일정과 지원 예정.
// 달력에는 마감일과 공지에 적힌 일정(결과 발표 · 성적 확인 등)을 넣는다. 묶고 거르는 규칙은 logic/calendar.dart에 있다. (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/calendar.dart';
import '../logic/deadline.dart';
import '../models/notice.dart';
import '../models/period.dart';
import '../models/profile.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/plan_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import '../widgets/band_card.dart';
import '../widgets/dashed_box.dart';
import '../widgets/deadline_card.dart';
import '../widgets/event_line.dart';
import '../widgets/month_calendar.dart';
import '../widgets/plan_card.dart';
import '../widgets/state_views.dart';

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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 띠 위라 상태 표시줄 글자를 밝게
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
    final planned = sortByDeadline([
      for (final n in notices)
        if (planVm.contains(n.id)) vm.dueOf(n),
    ]);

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
      _Heading(planned.isEmpty ? '지원 예정' : '지원 예정 ${planned.length}건'),
      if (planned.isEmpty) const _Empty(),
      for (final due in planned)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: PlanCard(due, profile),
        ),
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
      child: Text(
        text,
        style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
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
