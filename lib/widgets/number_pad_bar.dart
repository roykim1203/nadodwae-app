// 숫자 칸을 고르면 키보드 바로 위에 뜨는 막대. (모양 기준: docs/design.md 5절 "내 조건 폼")
// 아이폰 숫자 키패드에는 확인 키가 없어서, 오른쪽 "확인"으로 키보드를 닫는다.
import 'package:flutter/material.dart';

import '../theme.dart';

/// [child] 아래에 막대를 붙인다. 막대만큼 [child]가 짧아져서 입력 칸을 가리지 않는다.
class NumberPadBar extends StatefulWidget {
  const NumberPadBar({super.key, required this.child});

  final Widget child;

  @override
  State<NumberPadBar> createState() => _NumberPadBarState();
}

class _NumberPadBarState extends State<NumberPadBar> {
  bool _onNumberField = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_check);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_check);
    super.dispose();
  }

  /// 지금 고른 칸이 숫자 칸인지 본다. 칸이 바뀌거나 키보드를 닫을 때마다 불린다
  void _check() {
    final field = FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>();
    final onNumberField =
        field?.keyboardType.index == TextInputType.number.index;
    if (onNumberField != _onNumberField) {
      setState(() => _onNumberField = onNumberField);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: widget.child),
        if (_onNumberField)
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.bgSoft,
              border: Border(top: BorderSide(color: AppColors.inputLine)),
            ),
            child: Align(
              alignment: Alignment.centerRight,
              heightFactor: 1,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(72, 44),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: const Text(
                  '확인',
                  semanticsLabel: '확인, 키보드 닫기',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
