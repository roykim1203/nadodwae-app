// 새 공지 배너 — 앱이 켜져 있는 동안 새 공지를 찾으면 목록 위에 뜬다. (기준: docs/design.md 5 · 6절)
// 왜 움직이나: 방금 도착했다는 걸 알린다
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/judge.dart';
import '../models/notice.dart';
import '../theme.dart';
import '../viewmodels/tab_view_model.dart';
import 'keep_words.dart';
import 'motion.dart';
import 'verdict_pill.dart';

class NewNoticeBanner extends StatefulWidget {
  const NewNoticeBanner(
    this.notice, {
    super.key,
    required this.count,
    required this.judgement,
    required this.onOpen,
  });

  final Notice notice;
  final int count; // 한꺼번에 도착한 건수
  final Judgement judgement;
  final VoidCallback onOpen;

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

  /// 다른 탭이나 상세를 보는 동안 도착하면, 목록으로 돌아와 보일 때 내려온다
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible =
        context.watch<TabViewModel>().current == HomeTab.notices &&
        (ModalRoute.isCurrentOf(context) ?? true);
    if (!visible || _arrive.value > 0 || _arrive.isAnimating) return;
    reduceMotion(context) ? _arrive.value = 1 : _arrive.forward();
  }

  @override
  void dispose() {
    _curve.dispose();
    _arrive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onNavy = Theme.of(context).colorScheme.onPrimary;
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, -14 * (1 - _curve.value)), // 14만큼 위에서 내려온다
          child: child,
        ),
      ),
      child: Semantics(
        container: true,
        liveRegion: true, // 화면 낭독기가 도착을 바로 읽는다
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          decoration: const BoxDecoration(
            color: AppColors.navyDark,
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '새 공지${widget.count > 1 ? ' ${widget.count}건' : ''} · 방금 도착',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.sky,
                      ),
                    ),
                    const SizedBox(height: 4),
                    KeepText(
                      widget.notice.titleOrPlaceholder,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                        color: onNavy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        VerdictPill(widget.judgement.verdict),
                        Text(
                          widget.judgement.shownReason,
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
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: onNavy,
                  foregroundColor: AppColors.navy,
                  minimumSize: const Size(60, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: const StadiumBorder(),
                ),
                onPressed: widget.onOpen,
                child: const Text('보기', semanticsLabel: '새 공지 보기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
