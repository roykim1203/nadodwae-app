// 뒤집히는 판정 배지 — 목록에서 쓴다. (기준: docs/design.md 6절)
// 왜 움직이나: 판정이 바뀐 배지만 뒤집어 무엇이 바뀌었는지 눈이 바로 가게
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/judge.dart';
import 'motion.dart';
import 'verdict_pill.dart';

class FlipVerdictPill extends StatefulWidget {
  const FlipVerdictPill(
    this.verdict, {
    super.key,
    this.from,
    this.ready = true,
    this.onFlip,
  });

  final Verdict verdict; // 새 판정
  final Verdict? from; // 이전 판정. null이면 바뀌지 않은 배지라 움직이지 않는다
  final bool ready; // false면 이전 판정으로 기다린다 (목록이 아직 가려져 있을 때)
  final VoidCallback? onFlip; // 뒤집기 시작 — 다시 뒤집지 않게 목록이 기록한다

  @override
  State<FlipVerdictPill> createState() => _FlipVerdictPillState();
}

class _FlipVerdictPillState extends State<FlipVerdictPill>
    with SingleTickerProviderStateMixin {
  // 0 = 이전 판정이 보임, 1 = 새 판정이 보임
  late final _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: widget.from == null ? 1 : 0,
  );
  late Verdict? _from = widget.from;
  ScrollPosition? _scroll;

  bool get _waiting =>
      widget.from != null && _flip.value == 0 && !_flip.isAnimating;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 화면 밖에 있던 배지는 스크롤해서 보일 때 뒤집는다
    _scroll?.removeListener(_startIfVisible);
    _scroll = Scrollable.maybeOf(context)?.position;
    _scroll?.addListener(_startIfVisible);
    _startAfterLayout();
  }

  @override
  void didUpdateWidget(FlipVerdictPill old) {
    super.didUpdateWidget(old);
    if (widget.from != null && widget.from != old.from) {
      _from = widget.from; // 새로 바뀐 판정
      _flip.value = 0;
    } else if (widget.from == null && !_flip.isAnimating) {
      _flip.value = 1;
    }
    _startAfterLayout();
  }

  @override
  void dispose() {
    _scroll?.removeListener(_startIfVisible);
    _flip.dispose();
    super.dispose();
  }

  /// 자리가 정해진 뒤에야 화면 안에 있는지 알 수 있다
  void _startAfterLayout() {
    if (_waiting) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startIfVisible());
    }
  }

  void _startIfVisible() {
    if (!mounted || !widget.ready || !_waiting) return;
    // 목록이 보이는 칸(아래 탭 위쪽) 안에 다 들어왔을 때만
    final box = context.findRenderObject()! as RenderBox;
    final list = _scroll?.context.storageContext.findRenderObject();
    if (list is RenderBox) {
      final top = box.localToGlobal(Offset.zero, ancestor: list).dy;
      if (top < 0 || top + box.size.height > list.size.height) return;
    }

    widget.onFlip?.call();
    // 움직임 줄이기면 뒤집지 않고 바로 새 판정으로
    reduceMotion(context) ? _flip.value = 1 : _flip.forward();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return VerdictPill(widget.verdict);
    return AnimatedBuilder(
      animation: _flip,
      builder: (context, _) {
        final from = _from;
        if (from == null || _flip.isCompleted) {
          return VerdictPill(widget.verdict);
        }
        // 앞 절반은 이전 판정이 접히고, 뒤 절반은 새 판정이 펴진다
        final t = Curves.easeOutCubic.transform(_flip.value);
        final firstHalf = t < 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.rotationX((firstHalf ? t : t - 1) * math.pi),
          child: VerdictPill(firstHalf ? from : widget.verdict),
        );
      },
    );
  }
}
