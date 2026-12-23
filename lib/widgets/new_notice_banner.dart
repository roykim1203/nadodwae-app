// 새 공지 배너 — 앱이 켜져 있는 동안 새 공지를 찾으면 목록 위에 내려온다. 누르면 상세로 간다.
// 3초 뒤에는 목록 첫 카드 자리로 내려가 흰 카드로 바뀐다(ArrivalFlight). 언제 시작하고 끝낼지는 목록 화면이 정한다.
// (기준: docs/design.md 5 · 6절)
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/judge.dart';
import '../models/notice.dart';
import '../theme.dart';
import '../viewmodels/tab_view_model.dart';
import 'keep_words.dart';
import 'verdict_pill.dart';

const _radius = BorderRadius.all(Radius.circular(16));

/// 왜 움직이나: 위에서 내려와 방금 도착했다는 걸 알린다.
/// 움직임 줄이기나 화면 낭독기를 쓰면 목록 화면이 이 배너를 만들지 않고 카드만 바로 보여 준다
class NewNoticeBanner extends StatefulWidget {
  const NewNoticeBanner(
    this.notice, {
    super.key,
    required this.count,
    required this.judgement,
    required this.onOpen,
    required this.onTime,
    required this.onLeave,
  });

  /// 배너 바깥 여백. 목록 화면이 배너가 있던 자리를 잴 때도 쓴다
  static const margin = EdgeInsets.fromLTRB(16, 0, 16, 10);

  /// 내려온 뒤 합쳐지기 전까지 보여 주는 시간
  static const stay = Duration(seconds: 3);

  final Notice notice;
  final int count; // 한꺼번에 도착한 건수
  final Judgement judgement;
  final VoidCallback onOpen;
  final VoidCallback onTime; // [stay]만큼 보여 줬다
  final VoidCallback onLeave; // 보여 주는 동안 다른 탭이나 화면으로 갔다

  @override
  State<NewNoticeBanner> createState() => _NewNoticeBannerState();
}

class _NewNoticeBannerState extends State<NewNoticeBanner>
    with SingleTickerProviderStateMixin {
  late final _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  late final _curve = CurvedAnimation(parent: _arrive, curve: Curves.easeOut);
  Timer? _stay; // 보여 주기 시작하면 생긴다

  /// 다른 탭 · 상세 · 시작 화면에 가려 있을 때 도착하면, 목록이 보일 때 내려온다
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (listIsVisible(context)) {
      _stay ??= Timer(NewNoticeBanner.stay, () => widget.onTime());
      _arrive.forward();
    } else if (_stay != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLeave();
      });
    }
  }

  @override
  void dispose() {
    _stay?.cancel();
    _curve.dispose();
    _arrive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, -14 * (1 - _curve.value)), // 14만큼 위에서 내려온다
          child: child,
        ),
      ),
      child: Padding(
        padding: NewNoticeBanner.margin,
        // 배너 전체가 버튼 하나다
        child: MergeSemantics(
          child: Semantics(
            button: true,
            liveRegion: true,
            child: Material(
              color: AppColors.navyDark,
              borderRadius: _radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onOpen,
                child: _BannerContent(
                  widget.notice,
                  count: widget.count,
                  judgement: widget.judgement,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 공지 목록이 정말 보이나: 공지 탭이고, 위에 쌓인 화면도 시작 화면도 없다
bool listIsVisible(BuildContext context) =>
    context.watch<TabViewModel>().current == HomeTab.notices &&
    (ModalRoute.isCurrentOf(context) ?? true) &&
    TickerMode.valuesOf(context).enabled; // 시작 화면이 덮고 있으면 꺼져 있다

class _BannerContent extends StatelessWidget {
  const _BannerContent(
    this.notice, {
    required this.count,
    required this.judgement,
  });

  final Notice notice;
  final int count;
  final Judgement judgement;

  @override
  Widget build(BuildContext context) {
    final reason = judgement.shownReason;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '새 공지${count > 1 ? ' $count건' : ''} · 방금 도착',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.sky,
                  ),
                ),
                const SizedBox(height: 4),
                KeepText(
                  notice.titleOrPlaceholder,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VerdictPill(judgement.verdict),
                    if (reason.isNotEmpty)
                      Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.sky,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.arrow_forward, size: 18, color: AppColors.sky),
        ],
      ),
    );
  }
}

/// 배너가 목록의 카드로 바뀌며 내려가는 동안 목록 위에 그리는 그림. Stack 바로 아래에 둔다.
/// 왜 움직이나: 방금 온 공지가 목록의 어디에 있는지 눈으로 따라가게 한다
class ArrivalFlight extends StatelessWidget {
  const ArrivalFlight({
    super.key,
    required this.progress,
    required this.from,
    required this.to,
    required this.notice,
    required this.count,
    required this.judgement,
    required this.card,
  });

  final Animation<double> progress; // 0 = 배너, 1 = 카드
  final Rect from; // 배너가 있던 자리
  final Rect to; // 배너 자리가 다 접힌 뒤 카드가 있을 자리
  final Notice notice;
  final int count;
  final Judgement judgement;
  final Widget card;

  @override
  Widget build(BuildContext context) {
    // 상자 크기가 바뀌어도 글자가 다시 줄바꿈되지 않게, 저마다 처음 폭 그대로 그리고 넘친 곳은 자른다
    Widget layer(double width, double opacity, Widget child) => OverflowBox(
      alignment: Alignment.topCenter,
      minWidth: width,
      maxWidth: width,
      minHeight: 0,
      maxHeight: double.infinity,
      child: Opacity(opacity: opacity, child: child),
    );
    final banner = _BannerContent(notice, count: count, judgement: judgement);

    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final t = progress.value;
        return Positioned.fromRect(
          rect: Rect.lerp(from, to, t)!,
          // 눌러도 아래의 목록으로 넘긴다. 낭독기에는 목록의 카드만 읽힌다
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Material(
                color: Color.lerp(
                  AppColors.navyDark,
                  Theme.of(context).colorScheme.surface,
                  t,
                ),
                borderRadius: _radius,
                clipBehavior: Clip.antiAlias,
                // 앞 절반은 배너 글자가 흐려지고, 뒤 절반은 카드 글자가 선명해진다
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (t < 0.5) layer(from.width, 1 - t * 2, banner),
                    if (t > 0.5) layer(to.width, t * 2 - 1, card),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
