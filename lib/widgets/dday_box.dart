// D-day 상자 — 지원 예정과 받은 알림의 왼쪽 칸. 7일 이내면 노란색 (기준: docs/design.md 4절)
import 'package:flutter/material.dart';

import '../theme.dart';

class DdayBox extends StatelessWidget {
  const DdayBox(this.daysLeft, {super.key});

  final int? daysLeft; // 원문에 마감일이 없으면 null

  @override
  Widget build(BuildContext context) {
    final (big, small) = switch (daysLeft) {
      null => ('미정', '날짜 미기재'),
      < 0 => ('끝', '마감됨'),
      0 => ('오늘', '마감'),
      final d => ('D-$d', '마감'),
    };
    final urgent = switch (daysLeft) {
      final d? => d >= 0 && d <= 7,
      null => false,
    };
    final color = urgent ? AppColors.checkText : AppColors.navy;

    return Container(
      constraints: const BoxConstraints(minWidth: 64),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: urgent ? AppColors.checkBg : AppColors.bgSoft,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Column(
        children: [
          Text(
            big,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
              height: 1.2,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            small,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
