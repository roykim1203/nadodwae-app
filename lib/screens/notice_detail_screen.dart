// 화면 2 — 상세: 왜 그렇게 판정했는지 조건 한 줄씩과 원문 근거로 보여 준다. (모양 기준: docs/design.md 5절)
// 오른쪽에서 밀려 들어오고, 왼쪽 끝에서 밀면 목록으로 돌아간다(widgets/motion.dart).
// 원문을 짧게 줄인 핵심 내용과 일정을 먼저 보여 준다. 원문 전체는 학교가 쓴 글이라 옮기지 않는다.
// 조건 미정리 공지에는 AI 조건 후보 카드가 나온다(판정에는 쓰지 않는다).
// 아래 버튼으로 원문을 바로 열거나 링크를 복사하고, 지원 예정에 담는다(POST /plans).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/device_bridge.dart';
import '../logic/judge.dart';
import '../models/detail.dart';
import '../models/notice.dart';
import '../models/period.dart';
import '../models/profile.dart';
import '../theme.dart';
import '../viewmodels/notice_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../widgets/ai_candidates_card.dart';
import '../widgets/band_card.dart';
import '../widgets/plan_toggle.dart';
import '../widgets/state_views.dart';
import '../widgets/verdict_pill.dart';

class NoticeDetailScreen extends StatelessWidget {
  const NoticeDetailScreen({super.key, required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticeViewModel>();
    final profile = context.watch<ProfileViewModel>().profile;
    if (profile == null) return const Scaffold(body: LoadingView());

    final judgement = vm.judgementOf(notice, profile);
    final detail = vm.detailOf(notice);
    final period = vm.periodTextOf(notice);
    // 안내 공지는 신청하는 것이 아니라서 조건과 지원 예정 담기를 보이지 않는다
    final isInfo = notice.kind == NoticeKind.info;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // 남색 띠 위라 상태 표시줄 글자를 밝게
      child: Scaffold(
        body: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            _Band(notice),
            BandCard(
              overlap: 30,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: _VerdictSummary(notice, judgement, profile),
            ),
            const SizedBox(height: 14),
            _summary(),
            if (judgement.verdict == Verdict.raw) AiCandidatesCard(notice),
            if (detail != null || period.isNotEmpty)
              _period(period, detail?.how ?? '', vm.dDay(notice)),
            if (!isInfo && judgement.rows.isNotEmpty)
              _conditions(judgement.rows),
            if (detail != null && detail.note.isNotEmpty) _note(detail.note),
            if (detail != null && detail.evidence.isNotEmpty) _evidence(detail),
          ],
        ),
        bottomNavigationBar: _ActionBar(notice, canPlan: !isInfo),
      ),
    );
  }

  /// 핵심 내용 — 채팅 AI가 원문을 읽고 줄인 글머리표와 일정
  Widget _summary() {
    return _Section(
      children: [
        const _SectionTitle('핵심 내용'),
        const SizedBox(height: 8),
        if (notice.summary.isEmpty)
          const Text('아직 내용을 정리하지 않은 공지예요. 원문에서 확인해 주세요.', style: _bodyStyle)
        else ...[
          for (final line in notice.summary) _Bullet(line),
          const SizedBox(height: 4),
          const Text(
            'AI가 원문을 읽고 짧게 줄였어요. 신청하기 전에 원문을 꼭 확인하세요.',
            style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.muted),
          ),
        ],
        if (notice.dates.isNotEmpty) ...[
          const SizedBox(height: 14),
          const _SectionTitle('일정'),
          const SizedBox(height: 6),
          for (final d in notice.dates) _DateLine(d),
        ],
      ],
    );
  }

  /// 신청 기간 · 마감 D-day · 신청 방법
  Widget _period(String period, String how, DDay? dDay) {
    return _Section(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const _SectionTitle('신청 기간'),
            if (dDay != null)
              Text(
                dDay.text,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: dDay.urgent ? AppColors.checkText : AppColors.navy,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          period.isEmpty ? '원문에 날짜가 적혀 있지 않아요' : period,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        if (how.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            how,
            style: const TextStyle(
              fontSize: 13,
              height: 1.55,
              color: AppColors.body,
            ),
          ),
        ],
      ],
    );
  }

  /// 조건 한 줄마다 충족 · 미충족 · 확인 필요와 내 값
  Widget _conditions(List<ConditionRow> rows) {
    return _Section(
      children: [
        _SectionTitle('지원 조건 ${rows.length}개'),
        const SizedBox(height: 6),
        for (final row in rows) ...[
          const Divider(height: 1, color: AppColors.bgSoft),
          _ConditionLine(row),
        ],
      ],
    );
  }

  /// 참고 — 조건은 아니지만 신청 전에 알아야 할 것
  Widget _note(String note) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.bgSoft,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(
              text: '참고  ',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: note),
          ],
        ),
        style: const TextStyle(
          fontSize: 13,
          height: 1.6,
          color: AppColors.body,
        ),
      ),
    );
  }

  /// 원문 근거 — 앱의 판정을 그대로 믿지 않고 원문 문장으로 확인하게 한다
  Widget _evidence(Detail detail) {
    return _Section(
      children: [
        const _SectionTitle('원문 근거'),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: '“'),
              ...evidenceSpans(detail.evidence, detail.evidenceHl),
              const TextSpan(text: '”'),
            ],
          ),
          style: const TextStyle(fontSize: 14, height: 1.7),
        ),
        const SizedBox(height: 10),
        const Text(
          '판정은 참고용이에요. 최종 확인은 원문으로 해 주세요.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}

const _bodyStyle = TextStyle(fontSize: 14, height: 1.55, color: AppColors.body);

/// 글머리표 한 줄. 점은 글자가 아니라 그림이라 화면 낭독기가 읽지 않는다
class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    // 글자를 키우면 점도 첫 줄의 가운데로 같이 내려간다
    final line = MediaQuery.textScalerOf(context).scale(14) * 1.55;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 5,
            height: 5,
            margin: EdgeInsets.only(top: (line - 5) / 2, right: 10),
            decoration: const BoxDecoration(
              color: AppColors.navy,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(child: Text(text, style: _bodyStyle)),
        ],
      ),
    );
  }
}

/// 일정 한 줄: 12/29(화)  성적 확인 · 정정 시작
class _DateLine extends StatelessWidget {
  const _DateLine(this.item);

  final NoticeDate item;

  @override
  Widget build(BuildContext context) {
    final day = DateTime.tryParse(item.date);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${day == null ? item.date : dayText(day)}  ',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            TextSpan(text: item.label),
          ],
        ),
        style: _bodyStyle,
      ),
    );
  }
}

/// 근거 문장에서 [highlight] 부분만 형광펜으로 칠한다.
/// 강조할 말이 비었거나 문장에 없으면 문장을 그대로 보여 준다.
List<TextSpan> evidenceSpans(String evidence, String highlight) {
  final at = highlight.isEmpty ? -1 : evidence.indexOf(highlight);
  if (at < 0) return [TextSpan(text: evidence)];
  return [
    TextSpan(text: evidence.substring(0, at)),
    TextSpan(
      text: highlight,
      style: const TextStyle(
        backgroundColor: AppColors.sky,
        color: AppColors.navyDark,
        fontWeight: FontWeight.w700,
      ),
    ),
    TextSpan(text: evidence.substring(at + highlight.length)),
  ];
}

/// 위쪽 남색 띠: 뒤로 · 분류 · 전공 · 날짜 · 제목
class _Band extends StatelessWidget {
  const _Band(this.notice);

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final onNavy = Theme.of(context).colorScheme.onPrimary;

    Widget pill(String text, {required bool filled}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: filled ? onNavy : null,
        shape: StadiumBorder(
          side: filled
              ? BorderSide.none
              : const BorderSide(color: AppColors.sky),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: filled ? AppColors.slate : onNavy,
        ),
      ),
    );

    return Material(
      color: AppColors.navy,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: '뒤로',
                    color: onNavy,
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Text(
                    '공지 상세',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.sky,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (notice.category.isNotEmpty)
                        pill(notice.category, filled: true),
                      if (notice.majors.isNotEmpty)
                        pill(notice.majors, filled: false),
                      Text(
                        [
                          if (notice.date.isNotEmpty) notice.dateText,
                          notice.sourceText,
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.sky,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: Text(
                      notice.titleOrPlaceholder,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                        height: 1.38,
                        color: onNavy,
                      ),
                    ),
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

/// 띠에 겹친 판정 카드
class _VerdictSummary extends StatelessWidget {
  const _VerdictSummary(this.notice, this.judgement, this.profile);

  final Notice notice;
  final Judgement judgement;
  final Profile profile;

  /// 판정을 풀어 쓴 문장
  String get _sentence {
    int count(Met met) => judgement.rows.where((r) => r.met == met).length;
    final major = profile.major.isEmpty ? '배정 전' : profile.major;
    return switch (judgement.verdict) {
      Verdict.ok => '조건 ${judgement.rows.length}개를 모두 충족해요.',
      Verdict.check =>
        '충족 ${count(Met.yes)}개 · 확인 필요 ${count(Met.unknown)}개예요. 아래에서 확인해 주세요.',
      Verdict.no when notice.kind == NoticeKind.staff =>
        '교원 채용 공고예요. 학생이 지원하는 공고가 아니에요.',
      Verdict.no => '${judgement.reason} · 이 조건이 맞지 않아요.',
      Verdict.all => '지원 자격 제한이 없어요.',
      Verdict.closed => '${judgement.reason} · 이미 끝난 공지예요.',
      Verdict.raw => '아직 조건을 정리하지 않은 공지예요. 원문에서 확인해 주세요.',
      Verdict.other => '내 전공($major)이 아닌 ${notice.majors} 전공 공지예요.',
      Verdict.info => '신청 없이 확인하는 공지예요. 날짜와 내용을 확인해 두세요.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                '내 조건으로 보면',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate,
                ),
              ),
            ),
            VerdictPill(judgement.verdict, label: '판정 결과'),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          judgement.verdict.label,
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
            height: 1.3,
            color: verdictColors(judgement.verdict).text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _sentence,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.55,
            color: AppColors.body,
          ),
        ),
      ],
    );
  }
}

/// 조건 한 줄: 아이콘 + 조건 문장 + "충족 · 내 평점 3.2". 색 말고 글자로도 결과를 알린다
class _ConditionLine extends StatelessWidget {
  const _ConditionLine(this.row);

  final ConditionRow row;

  @override
  Widget build(BuildContext context) {
    final (icon, background, color) = switch (row.met) {
      Met.yes => (Icons.check, AppColors.okBg, AppColors.okText),
      Met.no => (Icons.close, AppColors.errorBg, AppColors.error),
      Met.unknown => (
        Icons.question_mark,
        AppColors.checkBg,
        AppColors.checkText,
      ),
    };

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: background,
              child: Icon(icon, size: 15, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: row.met.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                        TextSpan(text: ' · ${row.mine}'),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: AppColors.muted,
                    ),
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

/// 흰 카드 한 칸
class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.4,
        ),
      ),
    );
  }
}

/// 맨 아래 "원문 열기" · "원문 링크 복사" · "지원 예정에 담기".
/// 원문은 기기의 브라우저로 연다(data/device_bridge.dart). 열지 못하면 링크를 복사한다
class _ActionBar extends StatelessWidget {
  const _ActionBar(this.notice, {required this.canPlan});

  final Notice notice;
  final bool canPlan; // 신청하는 공지만 지원 예정에 담는다

  String get link => notice.link;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await context.read<DeviceBridge>().openUrl(link)) return;
    await _copyLink(messenger, '원문을 열지 못해서 링크를 복사했어요 · 브라우저에 붙여 넣어 주세요');
  }

  Future<void> _copy(BuildContext context) => _copyLink(
    ScaffoldMessenger.of(context),
    '원문 링크를 복사했어요 · 브라우저에 붙여 넣으면 열려요',
  );

  Future<void> _copyLink(ScaffoldMessengerState messenger, String done) async {
    var message = done;
    try {
      await Clipboard.setData(ClipboardData(text: link));
    } on PlatformException {
      // 브라우저가 복사를 막은 경우: 복사됐다고 하지 않고 주소를 보여 준다
      message = '복사하지 못했어요 · $link';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: const Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 6),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (link.isNotEmpty) ...[
                OutlinedButton.icon(
                  onPressed: () => _open(context),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('원문 열기'),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: link.isEmpty ? null : () => _copy(context),
                      child: Text(
                        link.isEmpty ? '원문 링크가 없어요' : '원문 링크 복사',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  if (canPlan) ...[
                    const SizedBox(width: 8),
                    Expanded(child: PlanButton(notice)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
