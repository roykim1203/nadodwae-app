// 시작 화면 — 앱을 새로 켤 때 "나도 돼?"의 물음표가 체크로 뒤집히고 공지 화면으로 이어진다. (모양 기준: docs/design.md 6절)
// 왜 움직이나: 앱이 답하는 질문(나도 돼?)을 한 번 보여 주고, 공지를 읽는 시간을 채운다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/motion.dart';

/// 처음부터 끝까지 걸리는 시간 (1.2초 안쪽)
const startDuration = Duration(milliseconds: 1150);

/// [child] 위에 시작 화면을 잠깐 덮는다. 밑에서 [child]가 이미 그려지고 있어서 공지를 그동안 미리 읽는다.
/// StatefulWidget: 상태가 처음 만들어질 때, 곧 앱을 새로 켤 때만 나온다 (다른 앱에 다녀오면 나오지 않는다)
class StartGate extends StatefulWidget {
  const StartGate({super.key, required this.child});

  final Widget child;

  @override
  State<StartGate> createState() => _StartGateState();
}

class _StartGateState extends State<StartGate>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: startDuration);
  bool _show = true;

  @override
  void initState() {
    super.initState();
    _time.forward().whenComplete(_finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) _show = false; // 움직임 줄이기면 보여 주지 않는다
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _finish() {
    if (mounted && _show) setState(() => _show = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_show)
          Positioned.fill(
            // 화면 낭독기는 기다리지 않고 바로 아래 화면을 읽는다
            child: ExcludeSemantics(
              child: GestureDetector(
                onTap: _finish, // 누르면 바로 넘어간다
                child: StartScreen(time: _time),
              ),
            ),
          ),
      ],
    );
  }
}

/// 남색 바탕 가운데의 "나도 돼?" → "나도돼" + 체크
class StartScreen extends StatelessWidget {
  const StartScreen({super.key, required this.time});

  final Animation<double> time; // 0 → 1

  @override
  Widget build(BuildContext context) {
    // 0.45초 동안 질문을 읽고, 0.35초 동안 뒤집고, 마지막 0.2초에 흐려진다
    final flip = CurvedAnimation(
      parent: time,
      curve: const Interval(0.39, 0.7, curve: Curves.easeInOutCubic),
    );
    final fade = CurvedAnimation(
      parent: time,
      curve: const Interval(0.83, 1, curve: Curves.easeOut),
    );
    final white = Theme.of(context).colorScheme.onPrimary;
    final style = TextStyle(
      fontSize: 52,
      fontWeight: FontWeight.w900,
      letterSpacing: -2,
      height: 1.2,
      color: white,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 위라 상태 표시줄 글자를 밝게
      child: FadeTransition(
        opacity: ReverseAnimation(fade),
        child: Material(
          color: AppColors.navy,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FittedBox(
                fit: BoxFit.scaleDown, // 글자를 크게 키워도 화면을 넘지 않는다
                child: AnimatedBuilder(
                  animation: flip,
                  builder: (_, _) {
                    final t = flip.value;
                    final answered = t >= 0.5; // 반쯤 돌아 옆면일 때 바꿔 끼운다
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('나도', style: style),
                        SizedBox(width: 14 * (1 - t)), // "나도 돼" → "나도돼"
                        Text('돼', style: style.copyWith(color: AppColors.sky)),
                        SizedBox(width: 2 + 6 * t),
                        Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.002)
                            ..rotateY(math.pi * (answered ? t - 1 : t)),
                          child: answered
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 52,
                                  color: white,
                                )
                              : Text('?', style: style),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
