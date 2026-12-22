// 바텀 시트의 공통 모양 — 제목 · 스위치 줄 · 맨 아래 "완료". (기준: docs/design.md 5절 "바텀 시트")
import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

/// 시트 안의 보조 설명 글자
const sheetNote = TextStyle(fontSize: 12, height: 1.5, color: AppColors.muted);

/// 시트를 연다. 움직임 줄이기면 올라오는 움직임 없이 바로 보인다
Future<void> showAppSheet(
  BuildContext context, {
  required String title,
  required Widget body,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true, // 글자를 키워도 시트가 필요한 만큼 길어지게
  useSafeArea: true,
  sheetAnimationStyle: reduceMotion(context)
      ? AnimationStyle.noAnimation
      : null,
  builder: (context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ),
        body,
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () {
            // 방금 움직임 줄이기를 켰으면 시트도 내려가는 움직임 없이 바로 닫는다
            final navigator = Navigator.of(context);
            reduceMotion(context)
                ? navigator.removeRoute(ModalRoute.of(context)!)
                : navigator.pop();
          },
          child: const Text('완료'),
        ),
      ],
    ),
  ),
);

class SheetSwitch extends StatelessWidget {
  const SheetSwitch({
    super.key,
    required this.title,
    required this.note,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(note, style: sheetNote),
      value: value,
      onChanged: onChanged,
    );
  }
}
