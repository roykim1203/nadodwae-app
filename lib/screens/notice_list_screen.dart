// 화면 1 — 공지 목록: json-server GET → FutureBuilder로 로딩 · 오류 · 빈 · 데이터 4상태
// 맨 위 4칸(전체 · 연세대 · GLC · 내 전공)으로 올라온 곳을 나눠 본다(규칙은 logic/scope.dart).
// 그 아래 칩으로 판정을 골라 보고, "모두"에서는 판정별로 묶어 보여 준다. 최신순으로도 볼 수 있다(규칙은 logic/groups.dart).
// 카드마다 내 조건으로 판정한 배지를 보여 준다. 판정 규칙은 여기 쓰지 않는다(logic/judge.dart).
// 오른쪽 위 종은 받은 알림으로 간다. (모양 기준: docs/design.md 5절)
// 새 공지는 배너로 내려왔다가 목록 첫 카드 자리로 합쳐지고, 상세를 열 때까지 맨 위에 있다(6절).
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../logic/alerts.dart';
import '../logic/groups.dart';
import '../logic/judge.dart';
import '../logic/scope.dart';
import '../models/notice.dart';
import '../models/profile.dart';
import '../theme.dart';
import '../viewmodels/alert_view_model.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/reload.dart';
import '../viewmodels/settings_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import '../widgets/band_card.dart';
import '../widgets/flip_verdict_pill.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/navy_status_bar.dart';
import '../widgets/new_notice_banner.dart';
import '../widgets/notice_card.dart';
import '../widgets/state_views.dart';
import 'alerts_screen.dart';
import 'notice_detail_screen.dart';

/// 분류 메뉴. 교원 채용 공고(채용)는 학생용이 아니라서 메뉴에 넣지 않고 숨긴다
const _categories = ['일반', '학사', '장학', '취업', '모집'];

/// 목록의 한 줄: 공지와 내 조건으로 본 판정
typedef _Item = ({Notice notice, Judgement judgement});

/// StatefulWidget: 고른 칸 · 판정 · 정렬 · 분류는 이 화면에서만 쓰는 값이라 setState로 바꾼다.
/// 공지 데이터는 여러 화면이 같이 보므로 NoticeViewModel(Provider)에 있다.
class NoticeListScreen extends StatefulWidget {
  const NoticeListScreen({super.key});

  @override
  State<NoticeListScreen> createState() => _NoticeListScreenState();
}

class _NoticeListScreenState extends State<NoticeListScreen>
    with SingleTickerProviderStateMixin {
  NoticeScope _scope = NoticeScope.all; // 맨 위 4칸 중 고른 칸
  VerdictGroup? _group; // 고른 판정 칩. null = 모두
  NoticeSort _sort = NoticeSort.deadline; // 내 조건을 저장해도 고른 그대로 둔다
  String? _category; // null = 전체
  bool _showHiring = false; // 숨긴 채용 공고를 잠깐 펼쳐 봄
  bool? _hideHiring; // 알림 설정의 "교원 채용 공고 숨기기"
  bool _onlyEligible = true; // 알림 설정의 "안 되는 공지는 알리지 않기"
  bool _showBlocked = false; // "모두"에서 접어 둔 안 되는 공지를 펼쳐 봄

  /// 아직 뒤집지 않은 배지: 공지 번호 → 이전 판정. 뒤집기 시작하면 빼서 반복하지 않는다
  Map<int, Verdict> _toFlip = {};
  List<VerdictChange> _seenChanges = const [];
  int _seenSaves = 0;
  final _topKey = GlobalKey(); // 목록 맨 위로 올라갈 때 쓴다

  // ── 새 공지가 목록으로 합쳐지는 움직임 (모양은 widgets/new_notice_banner.dart) ──
  late final AnimationController _merge;
  late final CurvedAnimation _mergeCurve;
  final _stackKey = GlobalKey(); // 자리를 재는 기준
  final _bannerKey = GlobalKey();
  final _slotKey = GlobalKey(); // 카드가 들어갈 자리. 합쳐지기 전에는 높이가 0이다
  final _cardKey = GlobalKey();
  int _bannerNo = 0;
  _Flight? _flight; // 배너가 카드로 바뀌며 내려가는 중
  bool _folding = false; // 목록에 자리가 없어서 배너가 위로 접히는 중
  _Item? _landing; // 배너의 공지가 들어갈 카드. 지금 목록에 없으면 null
  Set<int> _shown = const {}; // 지금 목록에 있는 공지 번호

  /// 지금 목록에 없어서 보여 주지 못한 새 공지 → 점을 보일 칸. 칸을 열거나 목록에 나오면 뺀다
  final _missed = <Notice, Set<NoticeScope>>{};

  bool get _moving => _flight != null || _folding;

  @override
  void initState() {
    super.initState();
    _merge = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _merge.addStatusListener((status) {
      if (status.isCompleted) _finishArrival();
    });
    _mergeCurve = CurvedAnimation(parent: _merge, curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _mergeCurve.dispose();
    _merge.dispose();
    super.dispose();
  }

  /// 내 조건을 저장해 판정이 바뀌거나 설정이 바뀌면 불린다
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = listIsVisible(context);
    final bannerNo = context.watch<AlertViewModel>().bannerNo;
    if (bannerNo != _bannerNo) {
      _bannerNo = bannerNo; // 움직이는 도중에 또 오면 새 배너부터 다시 보여 준다
      _merge.stop();
      _flight = null;
      _folding = false;
    } else if (_moving && !visible) {
      _afterBuild(_finishArrival); // 움직이는 도중에 탭을 바꿨다
    }

    final hideHiring = context.watch<SettingsViewModel>().alerts.hideHiring;
    _onlyEligible = context.watch<SettingsViewModel>().alerts.onlyEligible;
    if (hideHiring != _hideHiring) {
      _hideHiring = hideHiring;
      _showHiring = false; // 스위치를 다시 켜면 펼쳐 둔 것도 접는다
    }

    final vm = context.watch<NoticeViewModel>();
    if (!identical(vm.changes, _seenChanges)) {
      _seenChanges = vm.changes;
      _toFlip = {for (final c in vm.changes) c.notice.id: c.from};
    }
    // 내 조건을 저장했다: 바뀐 공지가 걸러지거나 화면 밖에 있지 않게 처음 모습으로 돌아간다
    if (vm.saves != _seenSaves) {
      _seenSaves = vm.saves;
      _scope = NoticeScope.all;
      _group = null;
      _category = null;
      _showBlocked = false;
      _afterBuild(_goTop);
    }
  }

  void _goTop() {
    final top = _topKey.currentContext;
    if (top != null) Scrollable.maybeOf(top)?.position.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    // watch: ViewModel이 notifyListeners()하면 이 화면이 다시 그려진다
    final vm = context.watch<NoticeViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    final tabs = context.watch<TabViewModel>();

    return NavyStatusBar(
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: () async => reloadAll(context), // 아래로 당겨 새로고침
          child: FutureBuilder<List<Notice>>(
            future: vm.noticesFuture,
            builder: (context, snapshot) => Listener(
              onPointerDown: (_) => _interrupt(),
              child: NotificationListener<ScrollUpdateNotification>(
                onNotification: (_) {
                  _interrupt();
                  return false;
                },
                child: Stack(
                  key: _stackKey,
                  fit: StackFit.expand,
                  children: [
                    CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          key: _topKey,
                          child: _Header(
                            profile: profileVm.profile,
                            onProfile: () => tabs.go(HomeTab.profile),
                          ),
                        ),
                        ..._content(snapshot, vm, profileVm),
                      ],
                    ),
                    if ((_flight, _landing) case (final f?, final item?))
                      ArrivalFlight(
                        progress: _mergeCurve,
                        from: f.from,
                        to: f.to,
                        notice: item.notice,
                        count: f.count,
                        judgement: item.judgement,
                        card: _card(item, vm),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── 새 공지가 목록으로 합쳐지는 움직임 ──

  void _afterBuild(VoidCallback action) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) action();
      });

  /// 움직임 줄이기나 화면 낭독기를 쓰면 배너 없이 카드만 바로 보여 준다
  bool _still(BuildContext context) =>
      reduceMotion(context) || MediaQuery.accessibleNavigationOf(context);

  /// 배너를 다 보여 줬다: 카드 자리로 합치거나, 지금 목록에 없는 공지면 위로 접는다
  void _startMerge() {
    if (!mounted || _moving) return;
    if (_landing == null) {
      setState(() {
        _folding = true;
        _noteMissed();
      });
      _merge.forward(from: 0);
      return;
    }
    final banner = _rectOf(_bannerKey);
    final slot = _rectOf(_slotKey);
    final card = _rectOf(_cardKey);
    // 목록을 내려서 배너가 보이지 않으면 따라갈 눈길이 없다
    if (banner == null ||
        slot == null ||
        card == null ||
        banner.bottom <= MediaQuery.paddingOf(context).top) {
      return _finishArrival();
    }
    setState(() {
      _flight = (
        from: NewNoticeBanner.margin.deflateRect(banner),
        // 배너 자리가 접히는 만큼 카드 자리도 위로 올라온다
        to: Offset(card.left, slot.top - banner.height) & card.size,
        bannerSpace: banner.height,
        count: context.read<AlertViewModel>().banner.length,
      );
    });
    _merge.forward(from: 0);
  }

  Rect? _rectOf(GlobalKey key) {
    final stack = _stackKey.currentContext?.findRenderObject();
    final box = key.currentContext?.findRenderObject();
    if (stack is! RenderBox || box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero, ancestor: stack) & box.size;
  }

  /// 움직이는 도중에 누르거나 스크롤하면 바로 끝난 상태로 간다
  void _interrupt() {
    if (_moving) _finishArrival();
  }

  /// 끝난 상태: 배너가 없고, 카드는 목록의 제자리에 있다
  void _finishArrival() {
    _merge.stop();
    setState(() {
      _flight = null;
      _folding = false;
      _noteMissed();
    });
    context.read<AlertViewModel>().closeBanner();
  }

  /// 방금 온 공지 중 지금 목록에 없는 것은, 그 공지가 있는 칸에 점을 남긴다
  void _noteMissed() {
    final profile = context.read<ProfileViewModel>().profile;
    if (profile == null) return;
    final vm = context.read<NoticeViewModel>();
    for (final n in context.read<AlertViewModel>().banner) {
      if (_shown.contains(n.id)) continue;
      _missed.putIfAbsent(
        n,
        () => {
          for (final s in NoticeScope.values)
            if (vm.isIn(s, n, profile)) s,
        },
      );
    }
  }

  /// 배너 없이 바로 끝낸다. 화면 낭독기에는 어디에 있는지 말로 알린다
  void _arriveStill() {
    final banner = context.read<AlertViewModel>().banner;
    if (banner.isEmpty) return;
    if (MediaQuery.accessibleNavigationOf(context)) {
      final where = _shown.contains(banner.first.id)
          ? '목록 맨 위에 있어요'
          : '왔어요. 지금 보는 목록에는 없어요';
      SemanticsService.sendAnnouncement(
        View.of(context),
        '새 공지 ${banner.length}건이 $where. ${banner.first.titleOrPlaceholder}',
        Directionality.of(context),
      );
    }
    _finishArrival();
  }

  /// 남색 띠 아래 내용 — 4상태 중 하나
  List<Widget> _content(
    AsyncSnapshot<List<Notice>> snapshot,
    NoticeViewModel vm,
    ProfileViewModel profileVm,
  ) {
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    _landing = null;
    final profile = profileVm.profile;
    final error = snapshot.error ?? profileVm.error;
    // ① 로딩 (공지와 내 조건 중 하나라도 기다리는 중)
    if (snapshot.connectionState != ConnectionState.done ||
        (profile == null && error == null)) {
      return [fill(const LoadingView())];
    }
    // ② 오류
    if (error != null || profile == null) {
      return [
        fill(ErrorView(message: '$error', onRetry: () => reloadAll(context))),
      ];
    }
    final all = snapshot.data ?? const <Notice>[];
    // ③ 빈
    if (all.isEmpty) return [fill(const EmptyView())];

    final alerts = context.watch<AlertViewModel>();
    final arrived = alerts.banner.firstOrNull;
    final still = _still(context);
    if (arrived != null && still && listIsVisible(context)) {
      _afterBuild(_arriveStill);
    }
    final feedText = vm.feedText;
    List<Widget> top() => [
      // 데모 모드: 언제 최신 공지를 확인했는지
      if (feedText != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: KeepText(
              feedText,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ),
      if (arrived != null && !still)
        SliverToBoxAdapter(
          child: _flight != null
              // 배너가 떠난 자리가 카드가 내려가는 것과 같은 시간에 접힌다
              ? _space(_flight!.bannerSpace, 0)
              : AnimatedBuilder(
                  animation: _mergeCurve,
                  builder: (context, banner) => ClipRect(
                    key: _bannerKey,
                    clipBehavior: _folding ? Clip.hardEdge : Clip.none,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: _folding ? 1 - _mergeCurve.value : 1,
                      child: banner,
                    ),
                  ),
                  child: NewNoticeBanner(
                    arrived,
                    key: ValueKey(alerts.bannerNo),
                    count: alerts.banner.length,
                    judgement: vm.judgementOf(arrived, profile),
                    onOpen: () {
                      _finishArrival();
                      _open(arrived);
                    },
                    onTime: _startMerge,
                    onLeave: _finishArrival,
                  ),
                ),
        ),
      SliverToBoxAdapter(child: _scopeButtons()),
    ];
    final isMajorScope = _scope == NoticeScope.major;
    // 전공 배정 전이면 "내 전공"에 보여 줄 공지를 정할 수 없다
    if (isMajorScope && profile.major.isEmpty) {
      _shown = const {};
      return [...top(), const SliverToBoxAdapter(child: _PickMajor())];
    }

    final hideHiring = _hideHiring ?? true;
    // ④ 데이터 (순서는 ViewModel이 최신 날짜순으로 맞춰 준다)
    final scoped = [
      for (final n in all)
        if (vm.isIn(_scope, n, profile)) n,
    ];
    // 고른 전공의 공지가 하나도 없으면 0건 줄 대신 까닭을 알린다
    if (isMajorScope && scoped.isEmpty) {
      _shown = const {};
      return [...top(), const SliverToBoxAdapter(child: _NoMajorNotice())];
    }
    final inCategory = [
      for (final n in scoped)
        if (_category == null
            ? _showHiring || !hideHiring || !n.isHiring
            : n.category == _category)
          (notice: n, judgement: vm.judgementOf(n, profile)),
    ];
    // 고른 칩의 공지만 남긴다. 묶는 규칙은 logic/groups.dart
    VerdictGroup groupIn(_Item i) => groupOf(i.judgement.verdict);
    final byId = {
      for (final i in inCategory)
        if (_group == null || groupIn(i) == _group) i.notice.id: i,
    };
    // 새 공지는 읽을 때까지 맨 위에 둔다. 알리지 않는 새 공지(안 되는 공지)는 알린 것 다음이다
    bool isTold(_Item i) =>
        shouldAnnounce(i.judgement.verdict, onlyEligible: _onlyEligible);
    // 방금 저장해 판정이 바뀐 공지는 "모두"의 맨 위 묶음에서 배지를 뒤집는다.
    // 제자리에 두면 미해당으로 바뀐 공지가 접힌 묶음에 들어가 보이지 않는다
    final changedIds = {
      if (_group == null)
        for (final c in vm.changes) c.notice.id,
    };
    final pinned = [
      for (final id in vm.pinned)
        if (byId[id] case final i?
            when vm.isNew(i.notice) || !changedIds.contains(id))
          i,
    ];
    final first = [...pinned.where(isTold), ...pinned.where((i) => !isTold(i))];
    final firstIds = {for (final i in first) i.notice.id};
    final changed = [
      for (final id in changedIds)
        if (!firstIds.contains(id)) ?byId[id],
    ];
    // 맨 위에 둔 것을 뺀 나머지 (최신순)
    final rest = [
      for (final i in byId.values)
        if (!firstIds.contains(i.notice.id) &&
            !changedIds.contains(i.notice.id))
          i,
    ];
    final sections = [
      for (final s in sectionsBy(_sort, [
        for (final i in rest) vm.dueOf(i.notice),
      ], (due) => groupIn(byId[due.notice.id]!)))
        (
          title: s.title,
          items: [for (final due in s.items) byId[due.notice.id]!],
        ),
    ];
    // 칩을 골랐거나 최신순이면 한 줄뿐이라 제목 없이 이어서 보여 준다
    if (_group != null || (_sort == NoticeSort.newest && changed.isEmpty)) {
      first.addAll([for (final s in sections) ...s.items]);
      sections.clear();
    }

    // 배너로 알리는 공지는 합쳐질 때까지 목록에서 자리만 잡아 둔다
    final landing = _landing = still ? null : byId[arrived?.id];
    if (landing != null) first.remove(landing);

    _shown = byId.keys.toSet();
    _missed.removeWhere(
      (n, scopes) =>
          scopes.isEmpty || _shown.contains(n.id) || !vm.isNew(n), // 이제 봤다
    );
    int count(VerdictGroup g) =>
        inCategory.where((i) => groupIn(i) == g).length;
    // 채용은 안 되는 공지라, 칩이나 분류를 고르면 어차피 나오지 않는다. 숨김 안내는 다 볼 때만 보여 준다
    final hiringCount = _group == null && _category == null && hideHiring
        ? scoped.where((n) => n.isHiring).length
        : 0;

    // 묶음 제목. 위에 아무것도 없는 첫 제목은 건수 줄에 붙인다
    var isFirst = first.isEmpty && landing == null;
    Widget title(String text, {Widget? action}) {
      final widget = _GroupTitle(text, isFirst: isFirst, action: action);
      isFirst = false;
      return SliverToBoxAdapter(child: widget);
    }

    final blocked = [
      for (final i in rest)
        if (groupIn(i) == VerdictGroup.blocked) i,
    ];
    return [
      ...top(),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverToBoxAdapter(child: _groupChips(count)),
      ),
      SliverToBoxAdapter(child: _countLine(byId.length)),
      if (byId.isEmpty)
        SliverToBoxAdapter(child: EmptyView(message: _emptyMessage())),
      if (landing != null) _slot(landing, vm, gap: first.isEmpty ? 0 : 12),
      _cards(first, vm),
      if (changed.isNotEmpty) ...[title('방금 바뀐 공지'), _cards(changed, vm)],
      for (final s in sections) ...[
        // 최신순은 묶음 제목이 없지만, 위에 "방금 바뀐 공지"가 있으면 거기까지인지 알 수 있게 나눈다
        title(s.title ?? '나머지 공지'),
        _cards(s.items, vm),
      ],
      if (blocked.isNotEmpty && !_showBlocked)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, isFirst ? 4 : 24, 16, 0),
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _showBlocked = true),
              icon: const Icon(Icons.expand_more, size: 20),
              label: Text('안 되는 공지 ${blocked.length}건 보기'),
            ),
          ),
        ),
      if (blocked.isNotEmpty && _showBlocked) ...[
        title(
          '안 되는 공지 ${blocked.length}건',
          action: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(56, 44)),
            onPressed: () => setState(() => _showBlocked = false),
            child: const Text(
              '접기',
              semanticsLabel: '안 되는 공지 접기',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        _cards(blocked, vm),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
      if (hiringCount > 0)
        SliverToBoxAdapter(
          child: _hiddenLine(
            _showHiring
                ? '교원 채용 공고 $hiringCount건도 보고 있어요'
                : '교원 채용 공고 $hiringCount건은 숨겼어요',
            action: _showHiring ? '숨기기' : '보기',
            actionLabel: '교원 채용 공고 ${_showHiring ? '숨기기' : '보기'}',
            onPressed: () => setState(() {
              _showHiring = !_showHiring;
              if (_showHiring) _showBlocked = true; // 접힌 묶음에 들어가서 같이 펼친다
            }),
          ),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }

  /// 보여 줄 공지가 없을 때: 비었다는 사실과 다음에 할 일
  String _emptyMessage() {
    final what = switch (_group) {
      null => '볼 수 있는',
      VerdictGroup.eligible => '지원할 수 있는',
      VerdictGroup.check => '확인이 필요한',
      _ => '안내',
    };
    final where = [
      if (_scope != NoticeScope.all) _scope.label,
      ?_category,
    ].map((w) => '$w ').join();
    final next = switch (_group) {
      _ when _category != null => ' 분류를 전체로 바꿔 보세요.',
      null => '',
      VerdictGroup.eligible => ' 확인 필요도 살펴보세요.',
      _ => ' 모두에서 다른 공지를 살펴보세요.',
    };
    return '지금 $what $where공지가 없어요.$next';
  }

  Widget _cards(List<_Item> items, NoticeViewModel vm) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final (:notice, :judgement) = items[i];
          return _card(
            items[i],
            vm,
            badge: FlipVerdictPill(
              judgement.verdict,
              key: ValueKey(notice.id), // 다른 공지의 배지로 이어지지 않게
              from: _toFlip[notice.id],
              // 공지 탭이 보일 때 뒤집는다
              ready: context.read<TabViewModel>().current == HomeTab.notices,
              onFlip: () => _toFlip.remove(notice.id),
            ),
          );
        },
      ),
    );
  }

  Widget _card(_Item item, NoticeViewModel vm, {Widget? badge}) => NoticeCard(
    item.notice,
    judgement: item.judgement,
    dDay: vm.dDay(item.notice),
    badge: badge,
    isNew: vm.isNew(item.notice),
    onTap: () => _open(item.notice),
  );

  /// 배너가 합쳐질 카드 자리. 기다리는 동안에는 크기만 재 두고(높이 0),
  /// 합쳐지는 동안에는 빈 칸이 벌어진다. 카드 그림은 ArrivalFlight가 그 위에 그린다
  Widget _slot(_Item item, NoticeViewModel vm, {required double gap}) {
    final flight = _flight;
    return SliverToBoxAdapter(
      child: flight != null
          ? _space(0, flight.to.height + gap)
          : Offstage(
              key: _slotKey,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: KeyedSubtree(key: _cardKey, child: _card(item, vm)),
              ),
            ),
    );
  }

  /// 합쳐지는 동안 높이가 [from]에서 [to]로 바뀌는 빈 칸
  Widget _space(double from, double to) => AnimatedBuilder(
    animation: _mergeCurve,
    builder: (context, _) =>
        SizedBox(height: from + (to - from) * _mergeCurve.value),
  );

  void _open(Notice notice) => Navigator.of(
    context,
  ).push(motionRoute(context, NoticeDetailScreen(notice: notice)));

  /// 올라온 곳으로 나누는 4칸
  Widget _scopeButtons() {
    // 지금 목록에 없는 새 공지가 있는 칸
    final dots = {for (final scopes in _missed.values) ...scopes};
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: SegmentedButton<NoticeScope>(
        segments: [
          for (final s in NoticeScope.values)
            ButtonSegment(
              value: s,
              label: dots.contains(s)
                  ? _DottedLabel(s.label, onNavy: s == _scope)
                  : Text(s.label),
            ),
        ],
        selected: {_scope},
        showSelectedIcon: false, // 고른 칸은 남색으로 칠한다
        expandedInsets: EdgeInsets.zero, // 칸 너비를 꽉 채운다
        onSelectionChanged: (picked) => setState(() {
          _scope = picked.first;
          _category = null; // 칸마다 있는 분류가 달라서 처음으로 돌린다
          for (final scopes in _missed.values) {
            scopes.remove(_scope); // 칸을 열면 점이 사라진다
          }
        }),
      ),
    );
  }

  /// 판정 칩: 모두 · 지원 가능 · 확인 필요 · 안내. 하나만 고른다.
  /// 4개가 폭 360에서도 한 줄에 들어가게 칩의 안쪽 여백을 줄였다
  Widget _groupChips(int Function(VerdictGroup) count) {
    return Wrap(
      spacing: 4,
      children: [
        for (final g in [null, ...VerdictGroup.chips])
          ChoiceChip(
            label: Text(g == null ? '모두' : '${g.label} ${count(g)}'),
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            showCheckmark: false, // 체크 표시가 끼면 칩 너비가 바뀌어 옆 칩이 밀린다
            selected: _group == g,
            onSelected: (_) => setState(() => _group = g),
          ),
      ],
    );
  }

  /// 칩 아래 줄: 건수 · 정렬 메뉴 · 분류 메뉴 (이 화면에서만 쓰고 저장하지 않는다)
  Widget _countLine(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(
            '$count건',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          Wrap(
            spacing: 8,
            children: [
              _menu(
                '정렬',
                value: _sort,
                options: {for (final s in NoticeSort.values) s: s.label},
                onSelected: (s) => setState(() => _sort = s),
              ),
              _menu(
                '분류',
                // 메뉴는 null을 고르지 않은 것으로 여겨서, 전체를 빈 글자로 적는다
                value: _category ?? '',
                options: {'': '전체', for (final c in _categories) c: c},
                onSelected: (c) =>
                    setState(() => _category = c.isEmpty ? null : c),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// "정렬: 마감순"처럼 지금 고른 것을 적은 메뉴 버튼. 화면 낭독기는 "정렬, 마감순"으로 읽는다
  Widget _menu<T>(
    String name, {
    required T value,
    required Map<T, String> options,
    required ValueChanged<T> onSelected,
  }) {
    final picked = options[value] ?? '';
    return PopupMenuButton<T>(
      tooltip: '$name 고르기',
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final MapEntry(:key, value: label) in options.entries)
          PopupMenuItem(value: key, child: Text(label)),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '$name: $picked',
                semanticsLabel: '$name, $picked',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 22, color: AppColors.navy),
          ],
        ),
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

/// 배너가 카드 자리로 가는 길. 화면(Stack) 안의 자리로 적는다
typedef _Flight = ({
  Rect from, // 배너
  Rect to, // 카드. 배너 자리가 다 접힌 뒤의 자리다
  double bannerSpace, // 배너 자리의 높이 (여백까지)
  int count, // 배너에 적힌 건수
});

/// 새 공지가 있는 칸의 이름: 옆에 초록 점. 색만으로 알리지 않게 화면 낭독기에는 말로 읽어 준다
class _DottedLabel extends StatelessWidget {
  const _DottedLabel(this.text, {required this.onNavy});

  final String text;
  final bool onNavy; // 고른 칸은 남색 바탕이라 밝은 초록을 쓴다

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(text, semanticsLabel: '$text, 새 공지 있음')),
        Container(
          key: const Key('new-dot'),
          width: 7,
          height: 7,
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
            color: onNavy ? AppColors.newBg : AppColors.newText,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

/// 묶음 제목
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text, {required this.isFirst, this.action});

  final String text;
  final bool isFirst; // 위에 다른 카드가 없다
  final Widget? action; // 접기

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, isFirst ? 4 : 24, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// 목록 위의 안내 상자
class _InfoBox extends StatelessWidget {
  const _InfoBox(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: AppColors.bgSoft,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KeepText(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.body,
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(height: 12),
            action,
          ],
        ],
      ),
    );
  }
}

/// 고른 전공의 공지가 하나도 없을 때
class _NoMajorNotice extends StatelessWidget {
  const _NoMajorNotice();

  @override
  Widget build(BuildContext context) => const _InfoBox(
    '이 전공 홈페이지에는 최근 공지가 없어요. '
    'GLC 공지에서 전공 공지가 올라오면 여기에 보여 줘요.',
  );
}

/// 전공 배정 전에 "내 전공"을 골랐을 때
class _PickMajor extends StatelessWidget {
  const _PickMajor();

  @override
  Widget build(BuildContext context) {
    return _InfoBox(
      '내 조건에서 전공을 고르면 전공 공지를 보여 줘요',
      action: OutlinedButton(
        onPressed: () => context.read<TabViewModel>().go(HomeTab.profile),
        child: const Text('내 조건에서 전공 고르기'),
      ),
    );
  }
}

/// 위쪽 남색 띠와 겹친 내 조건 카드. 글자를 키우면 띠도 같이 커지도록 높이를 고정하지 않는다.
class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.onProfile});

  final Profile? profile; // 아직 읽지 못했으면 null (카드를 그리지 않는다)
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final onNavy = Theme.of(context).colorScheme.onPrimary;
    final profile = this.profile;

    final band = NavyBand(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: BandPill(
                        // 서버 없는 데모 모드는 json-server 버전과 헷갈리지 않게 표시한다
                        demoMode
                            ? 'GLC 학생용 · 내 조건 판정 · 데모'
                            : 'GLC 학생용 · 내 조건 판정',
                      ),
                    ),
                  ),
                  const _Bell(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                    '연세대 · GLC · 전공 공지를 내 조건으로 판정해요',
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
            padding: EdgeInsets.zero, // 카드 전체가 눌리게 여백은 버튼 안에 둔다
            child: _ProfileSummary(profile, onTap: onProfile),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// 종: 읽지 않은 알림 수를 보여 주고, 누르면 받은 알림이 위로 쌓인다(아래 탭이 가려진다)
class _Bell extends StatelessWidget {
  const _Bell();

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<AlertViewModel>().unread.length;
    return BandButton(
      tooltip: unread == 0 ? '받은 알림' : '받은 알림, 읽지 않은 알림 $unread건',
      icon: unread > 0 ? Icons.notifications : Icons.notifications_none,
      count: unread,
      onPressed: () => Navigator.of(
        context,
      ).push(motionRoute(context, const AlertsScreen())),
    );
  }
}

/// 무슨 조건으로 판정했는지 보여 주는 카드. 누르면 내 조건 탭으로 간다
class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary(this.profile, {required this.onTap});

  final Profile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final major = profile.major.isEmpty ? '전공 배정 전' : profile.major;
    return MergeSemantics(
      child: Semantics(
        button: true,
        onTapHint: '내 조건 탭으로 가기',
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
        ),
      ),
    );
  }
}
