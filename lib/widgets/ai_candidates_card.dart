// AI 조건 후보 카드 — "조건 미정리" 공지의 상세에만 나온다. (기준: docs/design.md 5절)
// 실시간 AI 연동 없이, 준비한 답을 5초 로딩 뒤 보여 준다. AI가 만든 것임을 늘 밝히고 판정에는 쓰지 않는다.
import 'package:flutter/material.dart';

import '../config.dart';
import '../data/ai_answer_source.dart';
import '../models/ai_answer.dart';
import '../models/notice.dart';
import '../theme.dart';
import 'keep_words.dart';
import 'notice_card.dart';
import 'state_views.dart';

/// StatefulWidget: 받아들임 · 버림은 이 화면에만 남기고 저장하지 않는다
class AiCandidatesCard extends StatefulWidget {
  const AiCandidatesCard(this.notice, {super.key});

  final Notice notice;

  @override
  State<AiCandidatesCard> createState() => _AiCandidatesCardState();
}

class _AiCandidatesCardState extends State<AiCandidatesCard> {
  Future<AiAnswer?>? _answer; // null = 아직 안 눌렀다
  final _accepted = <AiCandidate, bool>{}; // true 받아들임, false 버림

  void _ask() {
    final bundle = DefaultAssetBundle.of(context);
    setState(() {
      _answer = Future.delayed(
        aiMockDelay,
        () => readAiAnswer(bundle, widget.notice.id),
      );
    });
  }

  /// 같은 버튼을 다시 누르면 고르지 않은 것으로 돌아간다
  void _choose(AiCandidate c, bool accept) => setState(() {
    _accepted[c] == accept ? _accepted.remove(c) : _accepted[c] = accept;
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.bgSoft,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'AI가 만든 후보 · 준비한 예시 답변',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.slate,
            ),
          ),
          const SizedBox(height: 12),
          if (_answer == null)
            OutlinedButton(onPressed: _ask, child: const Text('AI로 조건 후보 보기'))
          else
            FutureBuilder<AiAnswer?>(future: _answer, builder: _result),
          const SizedBox(height: 12),
          const KeepText(
            '판정에는 쓰지 않아요. 원문을 읽고 따로 정리한 조건만 판정에 써요.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.body,
            ),
          ),
        ],
      ),
    );
  }

  /// 로딩 · 오류 · 빈(준비한 답 없음) · 데이터
  Widget _result(BuildContext context, AsyncSnapshot<AiAnswer?> snapshot) {
    const plain = TextStyle(fontSize: 13.5, height: 1.5);
    if (snapshot.connectionState != ConnectionState.done) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LoadingView(label: '준비한 예시 답변을 가져오는 중…'),
      );
    }
    if (snapshot.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '준비한 답을 읽지 못했어요.',
            style: plain.copyWith(color: AppColors.error),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _ask, child: const Text('다시 시도')),
        ],
      );
    }
    final answer = snapshot.data;
    if (answer == null || answer.candidates.isEmpty) {
      return const KeepText('이 공지는 준비한 예시 답변이 없어요', style: plain);
    }
    int count(bool accepted) =>
        _accepted.values.where((v) => v == accepted).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final c in answer.candidates)
          _CandidateTile(
            c,
            accepted: _accepted[c],
            onChoose: (accept) => _choose(c, accept),
          ),
        for (final n in answer.notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KeepText('참고 · $n', style: plain),
          ),
        Semantics(
          liveRegion: true,
          child: Text(
            '받아들임 ${count(true)} · 버림 ${count(false)}',
            style: plain.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// 후보 하나: 조건 문장 · 확신 정도 · 원문 근거 · 주의할 점 · 받아들임/버림
class _CandidateTile extends StatelessWidget {
  const _CandidateTile(
    this.candidate, {
    required this.accepted,
    required this.onChoose,
  });

  final AiCandidate candidate;
  final bool? accepted; // null = 아직 고르지 않음
  final ValueChanged<bool> onChoose;

  @override
  Widget build(BuildContext context) {
    final c = candidate;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.confidence.isNotEmpty) ...[
            NoticePill(
              '확신 ${c.confidence}',
              tone: c.confidence == '낮음' ? PillTone.warn : PillTone.plain,
            ),
            const SizedBox(height: 6),
          ],
          KeepText(
            c.label,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          if (c.evidence.isNotEmpty) ...[
            const SizedBox(height: 4),
            KeepText(
              '원문 · “${c.evidence}”',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppColors.body,
              ),
            ),
          ],
          if (c.note.isNotEmpty) ...[
            const SizedBox(height: 4),
            KeepText(
              '주의 · ${c.note}',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppColors.checkText,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final (label, accept) in [('받아들임', true), ('버림', false)])
                ChoiceChip(
                  label: Text(label),
                  showCheckmark: false,
                  selected: accepted == accept,
                  onSelected: (_) => onChoose(accept),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
