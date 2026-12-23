// 일정 한 줄 — 공지에 적힌 날짜(결과 발표 · 성적 확인 등)의 이름과 공지 제목. 누르면 상세로 간다.
// (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';

import '../logic/calendar.dart';
import '../models/period.dart';
import '../screens/notice_detail_screen.dart';
import '../theme.dart';
import 'keep_words.dart';
import 'month_calendar.dart';
import 'motion.dart';
import 'notice_card.dart';

class EventLine extends StatelessWidget {
  const EventLine(this.event, {super.key});

  final EventItem event;

  @override
  Widget build(BuildContext context) {
    final notice = event.notice;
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const CalendarDot(DayDot.event), // 달력의 점과 같은 모양
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (event.planned) ...[
                        const NoticePill('담은 공지', tone: PillTone.warn),
                        const SizedBox(height: 6),
                      ],
                      KeepText(
                        event.label.isEmpty ? '일정' : event.label,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      KeepText(
                        '${dayText(event.day)} · ${notice.titleOrPlaceholder}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
