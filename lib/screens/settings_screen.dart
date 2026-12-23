// 설정(탭) — 알림 설정(GET · PATCH /settings) · 움직임 줄이기 · 공지 다시 불러오기 · 시연 도구 · 출처를
// 한 화면에 모은다. (모양 기준: docs/design.md 5절 "설정")
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../logic/alerts.dart';
import '../theme.dart';
import '../viewmodels/alert_view_model.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/reload.dart';
import '../viewmodels/reminder_view_model.dart';
import '../viewmodels/settings_view_model.dart';
import '../viewmodels/tab_view_model.dart';
import '../widgets/band_card.dart';

/// 보조 설명 글자
const _note = TextStyle(fontSize: 12, height: 1.5, color: AppColors.muted);

/// StatefulWidget: 설정 탭이 보일 때마다 알림 설정을 다시 읽는다 (앱을 켤 때 못 읽었을 수 있다)
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = context.watch<TabViewModel>().current == HomeTab.settings;
    if (visible && !_visible) {
      // 그리는 중에는 상태를 바꿀 수 없어서 이번 화면을 다 그린 뒤에 읽는다
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<SettingsViewModel>().load();
      });
    }
    _visible = visible;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 띠 위라 상태 표시줄 글자를 밝게
      child: Scaffold(
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: const [
            TitleBand(
              pill: '앱 설정',
              title: '설정',
              subtitle: '알림 · 움직임 · 시연 도구를 한곳에서 바꿔요',
            ),
            SizedBox(height: 16),
            _AlertSection(),
            _MotionSection(),
            _ReloadSection(),
            _ResetSection(),
            _DemoSection(),
            _Credits(),
          ],
        ),
      ),
    );
  }
}

const _allowGuide = '아이폰 설정 → 알림 → 나도돼에서 켜 주세요';

/// 알림 설정 — 마감 알림(아이폰만) · 안 되는 공지 · 교원 채용
class _AlertSection extends StatelessWidget {
  const _AlertSection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final now = vm.alerts;
    final reminders = context.watch<ReminderViewModel>();

    return _Section(
      title: '알림 설정',
      children: [
        if (reminders.supported)
          _SwitchLine(
            title: '마감 알림 받기',
            note:
                '담은 공지는 마감 3일 전 · 1일 전 · 당일, 지원할 수 있는 공지는 3일 전 오전 9시에 알려요. '
                '$deadlineAlertsWhenClosed $appOnlyAlerts',
            value: now.deadlineAlert,
            onChanged: (v) => reminders.turn(on: v),
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '$deadlineAlertsIphoneOnly $appOnlyAlerts',
              style: _note,
            ),
          ),
        // 켜지지 않은 스위치 바로 아래에서 이유와 켜는 방법을 알린다
        if (reminders.denied)
          Semantics(
            liveRegion: true,
            child: const Text(
              '알림이 꺼져 있어요 · $_allowGuide',
              style: TextStyle(fontSize: 12.5, color: AppColors.error),
            ),
          ),
        _SwitchLine(
          title: '안 되는 공지는 알리지 않기',
          note: '미해당 · 마감 · 다른 전공인 새 공지는 배너와 받은 알림에서 빼요. 판정이 바뀐 공지는 그대로 알려요.',
          value: now.onlyEligible,
          onChanged: (v) => vm.setAlerts(now.copyWith(onlyEligible: v)),
        ),
        _SwitchLine(
          title: '교원 채용 공고 숨기기',
          note: '공지 목록과 알림 모두에서 숨겨요.',
          value: now.hideHiring,
          onChanged: (v) => vm.setAlerts(now.copyWith(hideHiring: v)),
        ),
        // 되돌아간 스위치 바로 아래에서 이유를 알린다
        if (vm.saveFailed)
          Semantics(
            liveRegion: true,
            child: const Text(
              '저장하지 못해서 되돌렸어요 · 서버를 확인하고 다시 눌러 주세요.',
              style: TextStyle(fontSize: 12.5, color: AppColors.error),
            ),
          ),
      ],
    );
  }
}

class _MotionSection extends StatelessWidget {
  const _MotionSection();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();
    return _Section(
      title: '화면',
      children: [
        _SwitchLine(
          title: '움직임 줄이기',
          note:
              '배지 뒤집기 · 새 공지 배너 · 화면 전환 없이 바로 바꿔요. '
              '기기에서 ‘동작 줄이기’를 켜 두면 이 스위치와 상관없이 움직이지 않아요.',
          value: settings.forceReduceMotion,
          onChanged: settings.setForceReduceMotion,
        ),
      ],
    );
  }
}

class _ReloadSection extends StatelessWidget {
  const _ReloadSection();

  Future<void> _reload(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    reloadAll(context);
    String message;
    try {
      final notices = await context.read<NoticeViewModel>().noticesFuture;
      message = '공지 ${notices.length}건을 다시 불러왔어요';
    } catch (_) {
      message = '공지를 불러오지 못했어요 · 서버를 확인하고 다시 눌러 주세요.';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: '공지',
      children: [
        const Text('공지 목록을 아래로 당겨도 다시 불러와요.', style: _note),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _reload(context),
          child: const Text('공지 다시 불러오기'),
        ),
      ],
    );
  }
}

/// 내 조건 지우기 — 되돌릴 수 없어서 한 번 더 묻는다
class _ResetSection extends StatelessWidget {
  const _ResetSection();

  Future<void> _reset(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('내 조건을 지울까요?'),
        content: const Text(
          '내 조건 · 지원 예정 · 알림 설정이 처음 값(예시)으로 돌아가요. 지운 값은 되살릴 수 없어요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('지우기'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    var message = '내 조건을 지우고 처음 값으로 돌렸어요';
    try {
      await resetMine(context);
    } catch (_) {
      message = '지우지 못했어요 · 서버를 확인하고 다시 눌러 주세요.';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: '내 조건',
      children: [
        const Text('내 조건 · 지원 예정 · 알림 설정을 처음 값으로 돌려요.', style: _note),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _reset(context),
          child: const Text('내 조건 지우기'),
        ),
      ],
    );
  }
}

/// 시연 도구 — 발표에서 새 공지 도착과 목록의 4상태를 일부러 보여 준다
class _DemoSection extends StatelessWidget {
  const _DemoSection();

  /// 공지 탭에서, 주기마다 하는 새 공지 확인을 그대로 한 번 한다
  Future<void> _arrive(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final vm = context.read<NoticeViewModel>();
    final alerts = context.read<AlertViewModel>();
    context.read<TabViewModel>().goTop(HomeTab.notices);
    final bannerNo = alerts.bannerNo;
    final found = await vm.checkAsIfNew(demoArrivalId);
    if (alerts.bannerNo != bannerNo) return; // 배너로 알렸다
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            found
                ? '새 공지 1건이 왔지만 안 되는 공지라 알리지 않았어요'
                : '새 공지를 찾지 못했어요 · 서버를 확인하고 다시 눌러 주세요.',
          ),
        ),
      );
  }

  /// 앱을 꺼 두어도 알림이 온다는 것을 발표에서 바로 보여 준다
  Future<void> _notify(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final sent = await context.read<ReminderViewModel>().sendTest();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            sent
                ? '10초 뒤에 알림이 와요 · 앱을 닫고 기다려 보세요'
                : '알림을 보내지 못했어요 · $_allowGuide',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticeViewModel>();
    return _Section(
      title: '시연 도구 · 발표용',
      children: [
        const Text(
          '누르면 공지 목록으로 가서 보여 줘요. 로딩 · 오류 · 빈 목록은 정상을 고르면 돌아와요.',
          style: _note,
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () => _arrive(context),
          child: const Text('새 공지 도착'),
        ),
        if (context.watch<ReminderViewModel>().supported) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _notify(context),
            child: const Text('10초 뒤 알림 보내 보기'),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final state in DemoState.values)
              ChoiceChip(
                label: Text(state.label),
                showCheckmark: false,
                selected: vm.demoState == state,
                onSelected: (_) {
                  // 목록이 보여야 로딩(3초)을 볼 수 있어서 공지 탭으로 간다
                  context.read<TabViewModel>().go(HomeTab.notices);
                  vm.setDemoState(state);
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// 출처와 AI 안내 (문구는 docs/design.md 1절에 정해 둔 그대로)
class _Credits extends StatelessWidget {
  const _Credits();

  @override
  Widget build(BuildContext context) {
    // 서버(json-server)에 저장할 때는 사실이 아니므로 휴대폰에만 저장할 때만 적는다
    final savesOnPhone = context.watch<SettingsViewModel>().savesOnPhone;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Text(
        '${savesOnPhone ? '내 조건은 이 휴대폰에만 저장하고 어디로도 보내지 않아요.\n' : ''}'
        '학생 개인 프로젝트 · 학교 공식 앱이 아니에요\n'
        '디자인 참고: 응용정보공학전공 홈페이지 · 글꼴: Paperlogy (SIL OFL 1.1)\n'
        '공지 조건 요약은 AI가 원문을 읽고 정리했어요. 신청하기 전에 꼭 원문을 확인하세요.',
        style: const TextStyle(
          fontSize: 11.5,
          height: 1.6,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

/// 제목이 있는 흰 카드 한 칸
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      // 스위치 줄의 누른 자국이 카드 위에 보이게 Material로 그린다
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: AppColors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchLine extends StatelessWidget {
  const _SwitchLine({
    required this.title,
    required this.note,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(note, style: _note),
      value: value,
      onChanged: onChanged,
    );
  }
}
