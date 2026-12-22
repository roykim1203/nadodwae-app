// 지원 예정에 담기 · 빼기 — 상세와 지원 예정 화면이 같이 쓴다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/notice.dart';
import '../viewmodels/plan_view_model.dart';

/// 서버가 실패하면 ViewModel이 화면을 되돌리고, 여기서 알려 준다
Future<void> togglePlan(BuildContext context, Notice notice) async {
  final messenger = ScaffoldMessenger.of(context);
  final vm = context.read<PlanViewModel>();
  final removing = vm.contains(notice.id);
  try {
    await vm.toggle(notice.id);
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '지원 예정${removing ? '에서 빼지' : '에 담지'} 못했어요 · 서버를 확인하고 다시 눌러 주세요.',
          ),
        ),
      );
  }
}

class PlanButton extends StatelessWidget {
  const PlanButton(this.notice, {super.key});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final planned = context.watch<PlanViewModel>().contains(notice.id);
    void toggle() => togglePlan(context, notice);
    return planned
        ? OutlinedButton(onPressed: toggle, child: const Text('지원 예정에서 빼기'))
        : FilledButton(onPressed: toggle, child: const Text('지원 예정에 담기'));
  }
}
