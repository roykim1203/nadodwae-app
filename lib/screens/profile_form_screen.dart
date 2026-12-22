// 화면 3 — 내 조건: Form + 입력 검증 → PATCH /profile. 저장하면 모든 공지를 다시 판정한다.
// 전공만 필수이고 나머지는 비워도 된다. 실명과 학번은 받지 않는다. (모양 기준: docs/design.md 5절)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/major.dart';
import '../models/profile.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../widgets/app_settings_sheet.dart';
import '../widgets/band_card.dart';
import '../widgets/dark_pattern_demo.dart';

// ── 입력 검증 규칙 (테스트: test/profile_form_test.dart) ──

/// 0~[max] 정수. 비워 둔 칸은 통과한다
String? integerError(String? input, int max) {
  final text = (input ?? '').trim();
  if (text.isEmpty) return null;
  final value = RegExp(r'^\d+$').hasMatch(text) ? int.tryParse(text) : null;
  return value == null || value > max ? '0~$max 사이 정수로' : null;
}

/// 0.0~4.3, 소수 둘째 자리까지. 비워 둔 칸은 통과한다
String? gpaError(String? input) {
  final text = (input ?? '').trim();
  if (text.isEmpty) return null;
  if (RegExp(r'^\d\.\d{3,}$').hasMatch(text)) return '소수 둘째 자리까지';
  final value = RegExp(r'^\d(\.\d{1,2})?$').hasMatch(text)
      ? double.tryParse(text)
      : null;
  return value == null || value > 4.3 ? '0.0~4.3 사이로' : null;
}

/// StatefulWidget: 입력 중인 글자처럼 이 화면 안에서만 바뀌는 값을 가진다.
/// 저장하면 true를 돌려주며 닫힌다.
class ProfileFormScreen extends StatefulWidget {
  const ProfileFormScreen({super.key, required this.initial});

  final Profile initial; // 지금 저장돼 있는 내 조건

  @override
  State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _semesters = _controller(widget.initial.semesters);
  late final _credits = _controller(widget.initial.credits);
  late final _toefl = _controller(widget.initial.toefl);
  late final _gpa = TextEditingController(
    text: switch (widget.initial.gpa) {
      null => '',
      final gpa => gpaText(gpa),
    },
  );
  late String _major = widget.initial.major;
  late bool? _korean = widget.initial.korean; // null = 안 적음
  bool _triedSubmit = false; // 한 번 저장을 눌러 본 뒤부터는 입력할 때마다 다시 검사
  bool _saving = false;

  static TextEditingController _controller(int? value) =>
      TextEditingController(text: value == null ? '' : '$value');

  @override
  void dispose() {
    for (final c in [_semesters, _gpa, _credits, _toefl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    // 검증 실패면 틀린 칸 아래에 안내가 뜬다. 첫 번째 틀린 칸이 보이게 올려 준다
    final invalid = _formKey.currentState!.validateGranularly();
    setState(() => _triedSubmit = true);
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(invalid.first.context, alignment: 0.3);
      return;
    }

    final profileVm = context.read<ProfileViewModel>();
    final noticeVm = context.read<NoticeViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final before = profileVm.profile ?? widget.initial;
    setState(() => _saving = true);
    try {
      await profileVm.save(
        Profile(
          major: _major,
          semesters: int.tryParse(_semesters.text.trim()),
          gpa: double.tryParse(_gpa.text.trim()),
          credits: int.tryParse(_credits.text.trim()),
          toefl: int.tryParse(_toefl.text.trim()),
          korean: _korean,
        ),
      );
    } catch (_) {
      // 입력값은 컨트롤러에 그대로 있다. 화면을 닫지 않고 알리기만 한다
      if (!mounted) return;
      setState(() => _saving = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('저장하지 못했어요 · 입력한 값은 그대로 있어요. 서버를 확인하고 다시 눌러 주세요.'),
          ),
        );
      return;
    }
    noticeVm.compareVerdicts(before, profileVm.profile ?? before);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final noticeVm = context.watch<NoticeViewModel>();

    /// 칸 아래 작은 글자: 이 칸을 쓰는 공지 수
    String? usedBy(String field) {
      final count = noticeVm.noticesUsing(field);
      return count == 0 ? null : '공지 $count건이 써요';
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 띠 위라 상태 표시줄 글자를 밝게
      child: Scaffold(
        // ListView는 화면 밖 칸을 지워 검증에서 빠지게 하므로, 모든 칸을 그려 두는 스크롤을 쓴다
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Band(),
              BandCard(
                overlap: 28,
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _triedSubmit
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Guide(),
                      const SizedBox(height: 14),
                      _majorField(usedBy('major')),
                      const SizedBox(height: 14),
                      _pair(
                        _numberField(
                          '이수한 학기',
                          _semesters,
                          usedBy('semesters'),
                          (v) => integerError(v, 12),
                        ),
                        _numberField(
                          '전 학년 평점 (4.3)',
                          _gpa,
                          usedBy('gpa'),
                          gpaError,
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _pair(
                        _numberField(
                          '직전 학기 이수 학점',
                          _credits,
                          usedBy('credits'),
                          (v) => integerError(v, 24),
                        ),
                        _numberField(
                          'TOEFL iBT',
                          _toefl,
                          usedBy('toefl'),
                          (v) => integerError(v, 120),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _nationality(usedBy('korean')),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const DarkPatternDemo(),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? '저장하는 중…' : '저장하고 다시 판정'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.text,
                        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                        side: const BorderSide(color: AppColors.line),
                      ),
                      onPressed: () => showAppSettings(context),
                      child: const Row(
                        children: [
                          Expanded(
                            child: Text(
                              '앱 설정 · 시연 도구',
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                          Icon(Icons.chevron_right, color: AppColors.muted),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 두 칸을 나란히. 글자를 크게 키우면 좁아서 읽기 어려우므로 위아래로 놓는다
  Widget _pair(Widget left, Widget right) {
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [left, const SizedBox(height: 14), right],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 10),
        Expanded(child: right),
      ],
    );
  }

  Widget _numberField(
    String label,
    TextEditingController controller,
    String? helper,
    FormFieldValidator<String> validator, {
    bool decimal = false,
  }) {
    // 화면 낭독기가 위의 라벨과 칸을 하나로 읽게 묶는다
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FieldLabel(label),
          TextFormField(
            key: Key('field-$label'),
            controller: controller,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: '비워도 돼요',
              helperText: helper,
              errorMaxLines: 2,
            ),
            validator: validator,
          ),
        ],
      ),
    );
  }

  /// 전공: GET /majors + 맨 위 "아직 배정 전"
  Widget _majorField(String? helper) {
    final profileVm = context.watch<ProfileViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('전공', required: true),
        FutureBuilder<List<Major>>(
          future: profileVm.majorsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const _MajorNotice('전공 목록을 불러오는 중…');
            }
            if (snapshot.hasError) {
              return _MajorNotice(
                '전공 목록을 불러오지 못했어요',
                onRetry: profileVm.reloadMajors,
              );
            }
            final names = [
              for (final m in snapshot.data ?? const <Major>[]) m.name,
            ];
            return DropdownButtonFormField<String>(
              key: const Key('field-전공'),
              initialValue: _major,
              isExpanded: true, // 전공 이름이 길어도 칸 밖으로 넘치지 않게
              decoration: InputDecoration(
                helperText: helper == null ? null : '$helper · 전공 공지를 가를 때도 써요',
                helperMaxLines: 2,
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('아직 배정 전')),
                for (final name in names)
                  DropdownMenuItem(value: name, child: Text(name)),
                // 저장된 전공이 목록에 없어도 지우지 않고 그대로 보여 준다
                if (_major.isNotEmpty && !names.contains(_major))
                  DropdownMenuItem(value: _major, child: Text(_major)),
              ],
              onChanged: (v) => setState(() => _major = v ?? ''),
              validator: (v) => v == null ? '전공을 골라 주세요' : null,
            );
          },
        ),
      ],
    );
  }

  Widget _nationality(String? helper) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('국적'),
        SegmentedButton<bool?>(
          segments: const [
            ButtonSegment(value: true, label: Text('대한민국')),
            ButtonSegment(value: false, label: Text('외국')),
            ButtonSegment(value: null, label: Text('안 적음')),
          ],
          selected: {_korean},
          showSelectedIcon: false, // 체크 표시가 끼면 글자가 밀린다. 고른 칸은 남색으로 칠한다
          expandedInsets: EdgeInsets.zero, // 칸 너비를 꽉 채운다
          onSelectionChanged: (s) => setState(() => _korean = s.first),
        ),
        if (helper != null) ...[
          const SizedBox(height: 5),
          Padding(
            // 입력 칸 아래의 작은 글자와 시작 위치를 맞춘다
            padding: const EdgeInsets.only(left: 18),
            child: Text(
              helper,
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ),
        ],
      ],
    );
  }
}

/// 위쪽 남색 띠
class _Band extends StatelessWidget {
  const _Band();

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
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
              child: IconButton(
                tooltip: '뒤로',
                color: onNavy,
                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BandPill('판정 기준'),
                  const SizedBox(height: 10),
                  Semantics(
                    header: true,
                    child: Text(
                      '내 조건',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        height: 1.2,
                        color: onNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '판정에만 써요 · 모르는 칸은 비워 두세요',
                    style: TextStyle(fontSize: 13, color: AppColors.sky),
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

/// 맨 위 안내 상자
class _Guide extends StatelessWidget {
  const _Guide();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.bgSoft,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      child: const Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text:
                  '전공 말고는 모두 비워도 돼요. 공지마다 그 공지에 적힌 조건만 보고, '
                  '비운 칸이 필요한 공지는 ',
            ),
            TextSpan(
              text: '확인 필요',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.checkText,
              ),
            ),
            TextSpan(text: '로 보여 줘요. 실명과 학번은 받지 않아요.'),
          ],
        ),
        style: TextStyle(fontSize: 12.5, height: 1.55, color: AppColors.body),
      ),
    );
  }
}

/// 칸 위 라벨. 필수 칸에만 "필수" 알약을 붙인다
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          if (required)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: const ShapeDecoration(
                color: AppColors.navy,
                shape: StadiumBorder(),
              ),
              child: Text(
                '필수',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 전공 목록이 아직 없을 때 드롭다운 자리에 보이는 안내
class _MajorNotice extends StatelessWidget {
  const _MajorNotice(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            onRetry == null ? text : '$text ·',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
        if (onRetry != null)
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(56, 44)),
            onPressed: onRetry,
            child: const Text(
              '다시 시도',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}
