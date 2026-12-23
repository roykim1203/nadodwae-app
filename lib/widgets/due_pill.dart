// 마감 알약 — 시계 아이콘과 "D-5" · "오늘 마감" 글자. 마감이 가까울수록 색이 진해진다. (색 기준: docs/design.md 4절)
import 'package:flutter/material.dart';

import '../logic/deadline.dart';
import '../theme.dart';

/// 마감이 가까운 정도에 맞는 (바탕, 글자) 색. 마감 알약과 D-day 상자가 같이 쓴다
(Color, Color) dueColors(DueLevel level) => switch (level) {
  DueLevel.urgent => (AppColors.errorBg, AppColors.error),
  DueLevel.soon => (AppColors.soonBg, AppColors.soonText),
  DueLevel.later => (AppColors.bgSoft, AppColors.navy),
  DueLevel.quiet => (AppColors.bgSoft, AppColors.endedText),
};

class DuePill extends StatelessWidget {
  const DuePill(this.text, this.level, {super.key});

  final String text;
  final DueLevel level;

  @override
  Widget build(BuildContext context) {
    final (background, color) = dueColors(level);
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 3, 10, 3),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      // 시계 아이콘이 있어서 판정 배지("확인 필요")와 헷갈리지 않는다
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
