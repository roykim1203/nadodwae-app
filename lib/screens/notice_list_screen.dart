// 화면 1 — 공지 목록: json-server GET → FutureBuilder로 로딩 · 오류 · 빈 · 데이터 4상태
// 내 조건 카드 · 판정 배지 · 종 · 아래 탭은 다음 단계에서 붙인다. (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/notice.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../widgets/app_drawer.dart';
import '../widgets/motion.dart';
import '../widgets/notice_card.dart';
import '../widgets/state_views.dart';
import 'notice_detail_screen.dart';

/// 분류 칩. 교원 채용 공고(채용)는 학생용이 아니라서 칩에 넣지 않고 숨긴다
const _filters = ['일반', '학사', '장학', '취업'];
const _hiring = '채용';

/// StatefulWidget: 고른 분류 · 숨김 여부는 이 화면에서만 쓰는 값이라 setState로 바꾼다.
/// 공지 데이터는 여러 화면이 같이 보므로 NoticeViewModel(Provider)에 있다.
class NoticeListScreen extends StatefulWidget {
  const NoticeListScreen({super.key});

  @override
  State<NoticeListScreen> createState() => _NoticeListScreenState();
}

class _NoticeListScreenState extends State<NoticeListScreen> {
  String? _category; // null = 전체
  bool _showHiring = false;

  @override
  Widget build(BuildContext context) {
    // watch: ViewModel이 notifyListeners()하면 이 화면이 다시 그려진다
    final vm = context.watch<NoticeViewModel>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 띠 위라 상태 표시줄 글자를 밝게
      child: Scaffold(
        drawer: const AppDrawer(),
        body: RefreshIndicator(
          onRefresh: () async => vm.load(),
          child: FutureBuilder<List<Notice>>(
            future: vm.noticesFuture,
            builder: (context, snapshot) => CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _Header(onRefresh: vm.load)),
                ..._content(snapshot, vm),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 남색 띠 아래 내용 — 4상태 중 하나
  List<Widget> _content(
    AsyncSnapshot<List<Notice>> snapshot,
    NoticeViewModel vm,
  ) {
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    // ① 로딩
    if (snapshot.connectionState != ConnectionState.done) {
      return [fill(const LoadingView())];
    }
    // ② 오류
    if (snapshot.hasError) {
      return [fill(ErrorView(message: '${snapshot.error}', onRetry: vm.load))];
    }
    final all = snapshot.data ?? const <Notice>[];
    // ③ 빈
    if (all.isEmpty) return [fill(const EmptyView())];

    // ④ 데이터 (순서는 ViewModel이 최신 날짜순으로 맞춰 준다)
    final visible = [
      for (final n in all)
        if (_category == null
            ? _showHiring || n.category != _hiring
            : n.category == _category)
          n,
    ];
    // 분류를 고르면 채용은 어차피 대상이 아니라서, 숨김 안내는 '전체'에서만 보여 준다
    final hiringCount = _category == null
        ? all.where((n) => n.category == _hiring).length
        : 0;

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        sliver: SliverToBoxAdapter(child: _filterChips()),
      ),
      if (visible.isEmpty)
        SliverToBoxAdapter(
          child: EmptyView(message: '${_category ?? '보여 줄'} 공지가 없어요.'),
        ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => NoticeCard(
            visible[i],
            onTap: () => Navigator.of(context).push(
              motionRoute(context, NoticeDetailScreen(notice: visible[i])),
            ),
          ),
        ),
      ),
      if (hiringCount > 0) SliverToBoxAdapter(child: _hiringLine(hiringCount)),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }

  Widget _filterChips() {
    return Wrap(
      spacing: 8,
      children: [
        for (final c in [null, ..._filters])
          ChoiceChip(
            label: Text(c ?? '전체'),
            showCheckmark: false, // 체크 표시가 끼면 칩 너비가 바뀌어 옆 칩이 밀린다
            selected: _category == c,
            onSelected: (_) => setState(() => _category = c),
          ),
      ],
    );
  }

  /// 목록 맨 아래 — 숨긴 것이 있다는 사실을 알리고 바로 볼 수 있게 한다
  Widget _hiringLine(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            _showHiring ? '교원 채용 공고 $count건도 보고 있어요' : '교원 채용 공고 $count건은 숨겼어요',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(56, 44)),
            onPressed: () => setState(() => _showHiring = !_showHiring),
            child: Text(
              _showHiring ? '숨기기' : '보기',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// 위쪽 남색 띠. 글자를 키우면 띠도 같이 커지도록 높이를 고정하지 않는다.
class _Header extends StatelessWidget {
  const _Header({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final onNavy = Theme.of(context).colorScheme.onPrimary;

    return Material(
      color: AppColors.navy,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 템플릿 설정(데모 상태 · 움직임 줄이기)이 있는 서랍
                  IconButton(
                    tooltip: '메뉴',
                    color: onNavy,
                    icon: const Icon(Icons.menu),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                  IconButton(
                    tooltip: '새로고침',
                    color: onNavy,
                    icon: const Icon(Icons.refresh),
                    onPressed: onRefresh,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: ShapeDecoration(
                      color: onNavy,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      // 서버 없는 데모 모드는 json-server 버전과 헷갈리지 않게 표시한다
                      demoMode ? 'GLC 공지 · 내 조건 판정 · 데모' : 'GLC 공지 · 내 조건 판정',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    header: true,
                    child: Text.rich(
                      TextSpan(
                        text: '나도',
                        children: const [
                          TextSpan(
                            text: '돼',
                            style: TextStyle(color: AppColors.sky),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.4,
                        height: 1.2,
                        color: onNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '글로벌인재대학 공지를 내 조건으로 판정해요',
                    style: TextStyle(fontSize: 14, color: AppColors.sky),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
