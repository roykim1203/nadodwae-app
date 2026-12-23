// 공지 카드 — 목록에서 공지 한 건을 보여 준다. (모양 기준: docs/design.md 5절 "공지 카드")
import 'package:flutter/material.dart';

import '../logic/judge.dart';
import '../models/notice.dart';
import '../theme.dart';
import 'keep_words.dart';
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
    final reason = judgement.shownReason;

    // 카드 전체가 버튼 하나다. 화면 낭독기는 제목, 판정 순서로 한 번에 읽는다
    return Semantics(
      button: true,
      label: [
        notice.titleOrPlaceholder,
        judgement.verdict.label,
        reason,
        due?.text ?? '',
        isNew ? '새 공지' : '',
        notice.source,
        notice.category,
        if (notice.majors != notice.source) notice.majors,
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
                  // 1줄: 분류 · 출처 알약 · 전공 알약(글자를 키우면 다음 줄로 넘어간다) · 오른쪽에 판정 배지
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
                            NoticePill(notice.source),
                            if (notice.majors.isNotEmpty &&
                                notice.majors != notice.source)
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
                  KeepText(
                    notice.titleOrPlaceholder,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // 3줄: 판정 이유 (1줄)
                  if (reason.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      reason,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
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

/// 작은 알약의 색: 보통(출처 · 전공) · 남색(새 공지) · 노란색(판정 바뀜)
enum PillTone { plain, strong, warn }

/// 카드 위의 작은 알약 (출처 · 전공 이름 · "새 공지" · "판정 바뀜")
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
