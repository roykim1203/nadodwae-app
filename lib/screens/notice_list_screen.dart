// 화면 1 — 공지 목록: json-server GET → FutureBuilder로 로딩 · 오류 · 빈 · 데이터 4상태
// 카드마다 내 조건으로 판정한 배지를 보여 준다. 판정 규칙은 여기 쓰지 않는다(logic/judge.dart).
// 종 · 아래 탭은 다음 단계에서 붙인다. (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../logic/judge.dart';
import '../models/notice.dart';
import '../models/profile.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../widgets/app_drawer.dart';
import '../widgets/band_card.dart';
import '../widgets/flip_verdict_pill.dart';
import '../widgets/motion.dart';
import '../widgets/notice_card.dart';
import '../widgets/state_views.dart';
import 'notice_detail_screen.dart';
import 'profile_form_screen.dart';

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
  bool _hideBlocked = false; // 안 되는 공지(미해당 · 마감 · 다른 전공) 숨기기

  /// 아직 뒤집지 않은 배지: 공지 번호 → 이전 판정. 뒤집기 시작하면 빼서 반복하지 않는다
  Map<int, Verdict> _toFlip = {};
  bool _listVisible = true; // 내 조건 화면이 다 사라져 목록이 보이는지

  /// 내 조건을 고치고 돌아오면, 판정이 바뀐 공지를 알려 준다
  Future<void> _editProfile(Profile profile) async {
    final vm = context.read<NoticeViewModel>();
    final route = motionRoute<bool>(
      context,
      ProfileFormScreen(initial: profile),
    );
    final saved = await Navigator.of(context).push(route);
    if (saved != true || !mounted) return;

    setState(() {
      _toFlip = {for (final c in vm.changes) c.notice.id: c.from};
      _listVisible = false;
      // 숨겨 둔 공지의 판정이 바뀌었을 수 있으므로 모두 보이게 한다
      if (vm.changes.isNotEmpty) {
        _category = null;
        _hideBlocked = false;
      }
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(_changeMessage(vm.changes)),
          duration: const Duration(seconds: 6), // 제목까지 읽을 시간
        ),
      );

    // 화면 전환이 끝나 목록이 다 보인 뒤에 배지를 뒤집는다
    await route.completed;
    if (mounted) setState(() => _listVisible = true);
  }

  static String _changeMessage(List<VerdictChange> changes) {
    if (changes.isEmpty) return '다시 판정했어요 · 바뀐 공지는 없어요';
    final first = changes.first;
    return '판정이 바뀐 공지 ${changes.length}건'
        ' · ${first.notice.titleOrPlaceholder} → ${first.to.label}';
  }

  @override
  Widget build(BuildContext context) {
    // watch: ViewModel이 notifyListeners()하면 이 화면이 다시 그려진다
    final vm = context.watch<NoticeViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    // 판정에는 공지와 내 조건이 모두 필요해서 같이 다시 읽는다
    void reload() {
      vm.load();
      profileVm.load();
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 띠 위라 상태 표시줄 글자를 밝게
      child: Scaffold(
        drawer: const AppDrawer(),
        body: RefreshIndicator(
          onRefresh: () async => reload(),
          child: FutureBuilder<List<Notice>>(
            future: vm.noticesFuture,
            builder: (context, snapshot) => CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _Header(
                    profile: profileVm.profile,
                    onEdit: _editProfile,
                    onRefresh: reload,
                  ),
                ),
                ..._content(snapshot, vm, profileVm, reload),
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
    ProfileViewModel profileVm,
    VoidCallback reload,
  ) {
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    final profile = profileVm.profile;
    final error = snapshot.error ?? profileVm.error;
    // ① 로딩 (공지와 내 조건 중 하나라도 기다리는 중)
    if (snapshot.connectionState != ConnectionState.done ||
        (profile == null && error == null)) {
      return [fill(const LoadingView())];
    }
    // ② 오류
    if (error != null || profile == null) {
      return [fill(ErrorView(message: '$error', onRetry: reload))];
    }
    final all = snapshot.data ?? const <Notice>[];
    // ③ 빈
    if (all.isEmpty) return [fill(const EmptyView())];

    // ④ 데이터 (순서는 ViewModel이 최신 날짜순으로 맞춰 준다)
    final inCategory = [
      for (final n in all)
        if (_category == null
            ? _showHiring || n.category != _hiring
            : n.category == _category)
          (notice: n, judgement: vm.judgementOf(n, profile)),
    ];
    final visible = [
      for (final item in inCategory)
        if (!_hideBlocked || !item.judgement.verdict.isBlocked) item,
    ];
    final blockedCount = inCategory.length - visible.length;
    int count(Verdict v) =>
        inCategory.where((item) => item.judgement.verdict == v).length;
    // 분류를 고르면 채용은 어차피 대상이 아니라서, 숨김 안내는 '전체'에서만 보여 준다
    final hiringCount = _category == null
        ? all.where((n) => n.category == _hiring).length
        : 0;

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverToBoxAdapter(child: _filterChips()),
      ),
      SliverToBoxAdapter(
        child: _countLine(
          '${inCategory.length}건 · 지원 가능 ${count(Verdict.ok)}'
          ' · 확인 필요 ${count(Verdict.check)}',
        ),
      ),
      if (visible.isEmpty)
        SliverToBoxAdapter(
          child: EmptyView(
            message: ['지금 볼 수 있는', ?_category, '공지가 없어요.'].join(' '),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => NoticeCard(
            visible[i].notice,
            judgement: visible[i].judgement,
            dDay: vm.dDay(visible[i].notice),
            badge: FlipVerdictPill(
              visible[i].judgement.verdict,
              key: ValueKey(visible[i].notice.id), // 다른 공지의 배지로 이어지지 않게
              from: _toFlip[visible[i].notice.id],
              ready: _listVisible,
              onFlip: () => _toFlip.remove(visible[i].notice.id),
            ),
            onTap: () => Navigator.of(context).push(
              motionRoute(
                context,
                NoticeDetailScreen(notice: visible[i].notice),
              ),
            ),
          ),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
      if (blockedCount > 0)
        SliverToBoxAdapter(
          child: _hiddenLine(
            '안 되는 공지 $blockedCount건은 숨겼어요',
            action: '보기',
            actionLabel: '안 되는 공지 보기',
            onPressed: () => setState(() => _hideBlocked = false),
          ),
        ),
      if (hiringCount > 0)
        SliverToBoxAdapter(
          child: _hiddenLine(
            _showHiring
                ? '교원 채용 공고 $hiringCount건도 보고 있어요'
                : '교원 채용 공고 $hiringCount건은 숨겼어요',
            action: _showHiring ? '숨기기' : '보기',
            actionLabel: '교원 채용 공고 ${_showHiring ? '숨기기' : '보기'}',
            onPressed: () => setState(() => _showHiring = !_showHiring),
          ),
        ),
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

  /// 칩 아래 줄: 판정별 건수 · "안 되는 공지 숨기기" 스위치 (이 화면에서만 쓰고 저장하지 않는다)
  Widget _countLine(String counts) {
    void toggle(bool value) => setState(() => _hideBlocked = value);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 16, 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(
            counts,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          // 글자를 눌러도 스위치가 바뀌고, 화면 낭독기는 글자와 스위치를 하나로 읽는다
          MergeSemantics(
            child: InkWell(
              onTap: () => toggle(!_hideBlocked),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Flexible(
                    child: Text(
                      '안 되는 공지 숨기기',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Switch(value: _hideBlocked, onChanged: toggle),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 목록 맨 아래 — 숨긴 것이 있다는 사실을 알리고 바로 볼 수 있게 한다
  Widget _hiddenLine(
    String text, {
    required String action,
    required String actionLabel, // 화면 낭독기용. "보기"만 읽으면 무엇인지 모른다
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(56, 44)),
            onPressed: onPressed,
            child: Text(
              action,
              semanticsLabel: actionLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// 위쪽 남색 띠와 겹친 내 조건 카드. 글자를 키우면 띠도 같이 커지도록 높이를 고정하지 않는다.
class _Header extends StatelessWidget {
  const _Header({
    required this.profile,
    required this.onEdit,
    required this.onRefresh,
  });

  final Profile? profile; // 아직 읽지 못했으면 null (카드를 그리지 않는다)
  final ValueChanged<Profile> onEdit;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final onNavy = Theme.of(context).colorScheme.onPrimary;
    final profile = this.profile;

    final band = Material(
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BandPill(
                    // 서버 없는 데모 모드는 json-server 버전과 헷갈리지 않게 표시한다
                    demoMode ? 'GLC 공지 · 내 조건 판정 · 데모' : 'GLC 공지 · 내 조건 판정',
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
                    style: TextStyle(fontSize: 13, color: AppColors.sky),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        band,
        if (profile != null)
          BandCard(
            overlap: 28,
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
            child: _ProfileSummary(profile, onEdit: () => onEdit(profile)),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// 어떤 조건으로 판정했는지 보여 주는 카드
class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary(this.profile, {required this.onEdit});

  final Profile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final major = profile.major.isEmpty ? '전공 배정 전' : profile.major;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '내 조건 · $major',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                profile.summary,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
          onPressed: onEdit,
          child: const Text(
            '수정 →',
            semanticsLabel: '내 조건 수정',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
