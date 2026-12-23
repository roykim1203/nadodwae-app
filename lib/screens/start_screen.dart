// 시작 화면 — 앱을 새로 켤 때 "나도 돼?"를 보여 주고 최신 공지를 확인한다. 확인이 끝나면 물음표가 체크로 뒤집히고
// 공지 화면이 열린다. (모양 기준: docs/design.md 6절)
// 왜 움직이나: 최신 공지를 다 확인했다는 결과를 알린다. 확인하지 못했으면 체크로 바꾸지 않는다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';

/// 빨리 확인해도 질문을 읽을 수 있게 보여 주는 가장 짧은 시간
const questionTime = Duration(milliseconds: 800);

/// 이만큼 기다리면 무엇을 하는 중인지 글자로 알린다
const waitTextAfter = Duration(milliseconds: 1500);

const _flipTime = Duration(milliseconds: 350);
const _checkTime = Duration(milliseconds: 500); // 뒤집는 시간 + 체크를 보는 시간
const _fadeTime = Duration(milliseconds: 200);

/// [child] 위에 시작 화면을 덮는다. 밑에서 [child]가 이미 그려지고 있어서 공지를 그동안 읽는다.
/// StatefulWidget: 상태가 처음 만들어질 때, 곧 앱을 새로 켤 때만 나온다 (다른 앱에 다녀오면 나오지 않는다)
class StartGate extends StatefulWidget {
  const StartGate({super.key, required this.child});

  final Widget child;

  @override
  State<StartGate> createState() => _StartGateState();
}

class _StartGateState extends State<StartGate>
    with SingleTickerProviderStateMixin {
  // 언제 끝날지 모르는 기다림이라 길이가 정해진 AnimationController 대신 지난 시간을 직접 잰다
  late final Ticker _ticker;
  Duration _now = Duration.zero;
  Duration? _checkedAt; // 체크로 뒤집기 시작한 때
  Duration? _leaveAt; // 공지 화면을 열기 시작한 때
  bool? _confirmed; // 최신 공지를 확인했나. 아직 모르면 null
  bool _show = true;

  @override
  void initState() {
    super.initState();
    context.read<NoticeViewModel>().firstCheck.then((ok) => _confirmed = ok);
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    setState(() => _now = now);
    final checkedAt = _checkedAt;
    final leaveAt = _leaveAt;
    if (leaveAt != null) {
      if (now - leaveAt >= _fadeTime) _finish();
    } else if (checkedAt != null) {
      if (now - checkedAt >= _checkTime) _leaveAt = now;
    } else if (now >= latestWait) {
      _leaveAt = now; // 더 기다리지 않는다. 확인하지 못했으므로 체크로 바꾸지 않는다
    } else if (now >= questionTime && _confirmed != null) {
      _confirmed! ? _checkedAt = now : _leaveAt = now;
    }
  }

  void _finish() {
    if (!_show) return;
    _ticker.stop();
    setState(() => _show = false);
  }

  /// [from]부터 [length] 동안 0 → 1
  double _progress(Duration? from, Duration length) => from == null
      ? 0
      : ((_now - from).inMicroseconds / length.inMicroseconds).clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    // 움직임 줄이기면 기울이거나 뒤집거나 흐려지지 않고 글자만 바뀐다
    final still = reduceMotion(context);
    return Stack(
      children: [
        // 덮여 있는 동안에는 아래 화면의 움직임(새 공지 배너)을 시작하지 않는다
        TickerMode(enabled: !_show, child: widget.child),
        if (_show)
          Positioned.fill(
            // 화면 낭독기는 기다리지 않고 바로 아래 화면을 읽는다
            child: ExcludeSemantics(
              child: GestureDetector(
                onTap: _finish, // 누르면 바로 넘어간다
                child: Opacity(
                  opacity: still ? 1 : 1 - _progress(_leaveAt, _fadeTime),
                  child: StartScreen(
                    // 1.6초에 한 번 좌우로 기운다
                    tilt: still
                        ? 0
                        : 0.22 *
                              math.sin(
                                2 * math.pi * _now.inMilliseconds / 1600,
                              ),
                    flip: still
                        ? (_checkedAt == null ? 0 : 1)
                        : Curves.easeInOutCubic.transform(
                            _progress(_checkedAt, _flipTime),
                          ),
                    waiting: _checkedAt == null && _now >= waitTextAfter,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 남색 바탕 가운데의 "나도 돼?" → "나도돼" + 체크
class StartScreen extends StatelessWidget {
  const StartScreen({
    super.key,
    required this.tilt,
    required this.flip,
    required this.waiting,
  });

  final double tilt; // 기다리는 물음표가 기운 각도
  final double flip; // 0 = 물음표, 1 = 체크
  final bool waiting; // 오래 걸려서 글자로 알릴까

  @override
  Widget build(BuildContext context) {
    final white = Theme.of(context).colorScheme.onPrimary;
    final style = TextStyle(
      fontSize: 52,
      fontWeight: FontWeight.w900,
      letterSpacing: -2,
      height: 1.2,
      color: white,
    );
    final answered = flip >= 0.5; // 반쯤 돌아 옆면일 때 바꿔 끼운다
    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('나도', style: style),
        SizedBox(width: 14 * (1 - flip)), // "나도 돼" → "나도돼"
        Text('돼', style: style.copyWith(color: AppColors.sky)),
        SizedBox(width: 2 + 6 * flip),
        Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateZ(tilt * (1 - flip))
            ..rotateY(math.pi * (answered ? flip - 1 : flip)),
          child: answered
              ? Icon(Icons.check_rounded, size: 52, color: white)
              : Text('?', style: style),
        ),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 위라 상태 표시줄 글자를 밝게
      child: Material(
        color: AppColors.navy,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              // 글자를 크게 키워도 화면을 넘지 않는다
              FittedBox(fit: BoxFit.scaleDown, child: title),
              // 글자가 나타나도 제목이 움직이지 않게 아래 절반을 늘 비워 둔다
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: waiting
                      ? const KeepText(
                          '최신 공지를 확인하고 있어요',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: AppColors.sky),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
