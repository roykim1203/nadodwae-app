// 지원 예정에 담기 · 빼기 — 상세와 지원 예정 화면이 같이 쓴다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/notice.dart';
import '../viewmodels/plan_view_model.dart';
import 'keep_words.dart';

/// 담으면 어디서 볼 수 있는지 알린다. 서버가 실패하면 ViewModel이 화면을 되돌리고, 여기서 알려 준다
Future<void> togglePlan(BuildContext context, Notice notice) async {
  final messenger = ScaffoldMessenger.of(context);
  final vm = context.read<PlanViewModel>();
  final removing = vm.contains(notice.id);
  messenger.hideCurrentSnackBar();
  String? message;
  try {
    await vm.toggle(notice.id);
    if (!removing) message = '지원 예정에 담았어요. 일정의 책갈피에서 볼 수 있어요.';
  } catch (_) {
    message = '지원 예정${removing ? '에서 빼지' : '에 담지'} 못했어요 · 서버를 확인하고 다시 눌러 주세요.';
  }
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: KeepText(message)));
  }
}

class PlanButton extends StatelessWidget {
  const PlanButton(this.notice, {super.key, this.strong = true});

  final Notice notice;
  final bool strong; // 진한 버튼으로 권할지. 지원할 수 없는 공지에서는 false

  @override
  Widget build(BuildContext context) {
    final planned = context.watch<PlanViewModel>().contains(notice.id);
    void toggle() => togglePlan(context, notice);
    final label = Text(
      planned ? '지원 예정에서 빼기' : '지원 예정에 담기',
      textAlign: TextAlign.center,
    );
    // 일정 화면의 책갈피와 같은 아이콘. 담으면 채워진 모양이 된다
    final icon = Icon(
      planned ? Icons.bookmark : Icons.bookmark_border,
      size: 18,
    );
    // 버튼 두 개가 나란히 있어서, 아이콘이 들어가도 글자가 한 줄에 들어가게 여백을 줄인다
    const style = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
    );
    return planned || !strong
        ? OutlinedButton.icon(
            style: style,
            onPressed: toggle,
            icon: icon,
            label: label,
          )
        : FilledButton.icon(
            style: style,
            onPressed: toggle,
            icon: icon,
            label: label,
          );
  }
}
