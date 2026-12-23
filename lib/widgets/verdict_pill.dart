// 판정 배지 — 판정 8종의 모양을 이 파일 한 곳에서만 정한다. (기준: docs/design.md 4절)
// 색만으로 구분하지 않는다. 글자(지원 가능 등)를 늘 함께 보여 준다.
import 'package:flutter/material.dart';

import '../logic/judge.dart';
import '../theme.dart';

/// 판정별 색. 배경이 null이면 흰색, 테두리가 null이면 테두리 없음
({Color? background, Color text, Color? border}) verdictColors(Verdict v) =>
    switch (v) {
      Verdict.ok => (
        background: AppColors.okBg,
        text: AppColors.okText,
        border: null,
      ),
      Verdict.check => (
        background: AppColors.checkBg,
        text: AppColors.checkText,
        border: null,
      ),
      Verdict.no => (
        background: AppColors.bgSoft,
        text: AppColors.body,
        border: null,
      ),
      Verdict.all => (
        background: null,
        text: AppColors.navy,
        border: AppColors.navy,
      ),
      Verdict.closed => (
        background: AppColors.bgSoft,
        text: AppColors.endedText,
        border: AppColors.dashLine,
      ),
      Verdict.raw => (
        background: null,
        text: AppColors.endedText,
        border: AppColors.rawLine,
      ),
      Verdict.other => (
        background: AppColors.otherBg,
        text: AppColors.slate,
        border: null,
      ),
      Verdict.info => (
        background: AppColors.bgSoft,
        text: AppColors.navy,
        border: null,
      ),
    };

class VerdictPill extends StatelessWidget {
  const VerdictPill(this.verdict, {super.key, this.label});

  final Verdict verdict;
  final String? label; // 판정 글자 대신 쓸 말 (상세의 "판정 결과")

  @override
  Widget build(BuildContext context) {
    final colors = verdictColors(verdict);
    final border = colors.border;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.background ?? Theme.of(context).colorScheme.surface,
        // 마감 · 조건 미정리의 점선은 실선으로 그린다 (Flutter 기본 기능에 점선이 없다)
        shape: StadiumBorder(
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 안내는 지원할 수 있는지 가리는 판정이 아니라서 아이콘으로 한 번 더 구분한다
          if (verdict == Verdict.info) ...[
            Icon(Icons.info_outline, size: 13, color: colors.text),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label ?? verdict.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: colors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
