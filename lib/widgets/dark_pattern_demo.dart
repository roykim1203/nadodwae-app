// 다크패턴 예시 — 학습용 1개만. 내 조건 화면 아래에 늘 보인다. (모양 기준: docs/design.md 5절)
// 유형: "미리 체크된 선택" — 사용자가 고르지 않았는데 동의한 상태로 시작한다.
// 체크 값은 이 위젯 안에만 있고, 어디에도 저장하거나 보내지 않는다.
import 'package:flutter/material.dart';

import '../theme.dart';
import 'dashed_box.dart';
import 'keep_words.dart';

class DarkPatternDemo extends StatefulWidget {
  const DarkPatternDemo({super.key});

  @override
  State<DarkPatternDemo> createState() => _DarkPatternDemoState();
}

class _DarkPatternDemoState extends State<DarkPatternDemo> {
  bool _showHonest = false;
  bool _darkChecked = true; // ← 다크패턴: 처음부터 체크
  bool _honestChecked = false; // ← 정직한 버전: 처음엔 비어 있음

  @override
  Widget build(BuildContext context) {
    return DashedBox(
      color: AppColors.demoLine,
      background: AppColors.demoBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 한 줄에 다 들어가지 않으면(글자를 키웠을 때) 버튼이 다음 줄로 내려간다
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                const Text(
                  '다크패턴 예시 · 미리 체크된 선택',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.checkText,
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.checkText,
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: const StadiumBorder(),
                    side: const BorderSide(color: AppColors.demoLine),
                  ),
                  onPressed: () => setState(() => _showHonest = !_showHonest),
                  child: Text(
                    _showHonest ? '예시로 돌아가기' : '정직한 버전 보기',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          ...(_showHonest ? _honest() : _dark()),
          const SizedBox(height: 6),
          const KeepText(
            '학습용 예시라서 실제로 보내는 곳은 없어요',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  /// 나쁜 예: 미리 체크돼 있고, 무엇에 동의하는지는 작은 글씨다
  List<Widget> _dark() => [
    CheckboxListTile(
      value: _darkChecked,
      onChanged: (v) => setState(() => _darkChecked = v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      horizontalTitleGap: 4,
      title: const KeepText(
        '제휴 장학재단에 내 조건(학기·평점·어학) 제공에 동의합니다 (선택)',
        style: TextStyle(fontSize: 11, height: 1.45, color: AppColors.muted),
      ),
    ),
    const KeepText(
      '문제: 기본으로 체크돼 있고 글씨가 작아서 동의한 줄 모르고 넘어가요.',
      style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.body),
    ),
  ];

  /// 정직한 버전: 물어보고, 기본값과 "보내지 않아도 같다"는 걸 읽기 쉬운 크기로 알린다
  List<Widget> _honest() => [
    const KeepText(
      '내 조건을 제휴 장학재단에 보낼까요?',
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 4),
    const KeepText(
      '기본은 보내지 않아요. 보내지 않아도 판정은 똑같아요.',
      style: TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.body),
    ),
    CheckboxListTile(
      value: _honestChecked,
      onChanged: (v) => setState(() => _honestChecked = v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      horizontalTitleGap: 4,
      title: const Text(
        '보낼게요',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
  ];
}
