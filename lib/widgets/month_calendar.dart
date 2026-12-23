// 한 달 달력 — 일요일 시작. 마감과 일정이 있는 날에 점을 찍고, 날을 누르면 알려 준다.
// 점의 색만으로 구분하지 않게, 화면 낭독기와 아래 목록에는 글자로도 적는다. (모양 기준: docs/design.md 5절)
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/calendar.dart';
import '../theme.dart';

class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.days,
    required this.events,
    required this.onPick,
    required this.onMonth,
    required this.onToday,
  });

  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final Map<DateTime, List<DayItem>> days; // 날짜별 마감
  final Map<DateTime, List<EventItem>> events; // 날짜별 일정
  final ValueChanged<DateTime> onPick;
  final ValueChanged<DateTime> onMonth;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final cells = monthCells(month);
    // 글자를 키우면 칸도 같이 높아진다 (기본 48, 44보다 작아지지 않는다)
    final circle = math.max(
      32.0,
      MediaQuery.textScalerOf(context).scale(14.5) * 1.6,
    );

    return Material(
      color: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        // 폭 360에서도 한 칸이 44보다 좁아지지 않게 옆 여백을 작게 둔다
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    liveRegion: true, // 달을 넘기면 바뀐 달을 읽어 준다
                    child: Text(
                      '${month.year}년 ${month.month}월',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),
                TextButton(onPressed: onToday, child: const Text('오늘')),
                IconButton(
                  tooltip: '이전 달',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => onMonth(addMonths(month, -1)),
                ),
                IconButton(
                  tooltip: '다음 달',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => onMonth(addMonths(month, 1)),
                ),
              ],
            ),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final name in '일월화수목금토'.split(''))
                    Expanded(
                      child: Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            GridView.builder(
              primary: false, // 화면 전체의 스크롤과 따로 움직이지 않게
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: circle + 16,
              ),
              itemCount: cells.length,
              itemBuilder: (_, i) => switch (cells[i]) {
                null => const SizedBox.shrink(),
                final day => _DayCell(
                  day,
                  items: days[day] ?? const [],
                  events: events[day] ?? const [],
                  isToday: day == today,
                  isPast: day.isBefore(today),
                  isSelected: day == selected,
                  circle: circle,
                  onTap: () => onPick(day),
                ),
              },
            ),
            const SizedBox(height: 8),
            const Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              children: [
                _Legend(DayDot.planned, '담은 공지 마감'),
                _Legend(DayDot.deadline, '그 밖의 마감'),
                _Legend(DayDot.event, '안내 · 행사 일정'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 하루 한 칸: 숫자 + 마감과 일정의 점(합쳐서 최대 3개)
class _DayCell extends StatelessWidget {
  const _DayCell(
    this.day, {
    required this.items,
    required this.events,
    required this.isToday,
    required this.isPast,
    required this.isSelected,
    required this.circle,
    required this.onTap,
  });

  final DateTime day;
  final List<DayItem> items; // 담은 공지가 먼저
  final List<EventItem> events;
  final bool isToday;
  final bool isPast;
  final bool isSelected;
  final double circle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final planned = items.where((i) => i.planned).length;
    return Semantics(
      button: true,
      selected: isSelected,
      label: [
        '${day.month}월 ${day.day}일',
        if (isToday) '오늘',
        if (items.isEmpty && events.isEmpty) '마감 없음' else '마감 ${items.length}건',
        if (planned > 0) '담은 공지 $planned건',
        if (events.isNotEmpty) '일정 ${events.length}건',
      ].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: circle,
              height: circle,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: isSelected ? AppColors.navy : null,
                shape: StadiumBorder(
                  side: isToday
                      ? const BorderSide(color: AppColors.navy, width: 1.5)
                      : BorderSide.none,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: isToday || isSelected
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: isSelected
                        ? Theme.of(context).colorScheme.onPrimary
                        : isPast
                        ? AppColors.muted
                        : AppColors.text,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            // 점은 고른 날의 남색 바탕 밖에 찍어서 늘 같은 색으로 보인다
            SizedBox(
              height: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 3,
                children: [
                  for (final dot in dotsOf(items, events)) CalendarDot(dot),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 마감은 채운 점, 일정은 회색 테두리만 있는 빈 점
class CalendarDot extends StatelessWidget {
  const CalendarDot(this.dot, {super.key});

  final DayDot dot;

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(
      color: switch (dot) {
        DayDot.planned => AppColors.planDot,
        DayDot.deadline => AppColors.okText,
        DayDot.event => null,
      },
      border: dot == DayDot.event
          ? Border.all(color: AppColors.muted, width: 1.5)
          : null,
      shape: BoxShape.circle,
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend(this.dot, this.text);

  final DayDot dot;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CalendarDot(dot),
      const SizedBox(width: 5),
      Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ],
  );
}
