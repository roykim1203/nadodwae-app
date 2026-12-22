// 데이터 모양 — assets/ai/condition_candidates.json의 공지 하나 (AI가 만든 조건 후보, 준비한 예시 답변)
import 'json_read.dart';

/// 조건 후보 하나. 화면에 보여 주기만 하고 판정(logic/judge.dart)에는 넘기지 않는다
class AiCandidate {
  const AiCandidate({
    required this.label,
    this.evidence = '',
    this.confidence = '',
    this.note = '',
  });

  final String label; // 조건 문장
  final String evidence; // 원문 근거
  final String confidence; // 높음 · 중간 · 낮음
  final String note; // 주의할 점
}

class AiAnswer {
  const AiAnswer({required this.candidates, this.notes = const []});

  final List<AiCandidate> candidates;
  final List<String> notes; // 후보는 아니지만 알아 둘 것

  /// 이 공지에 준비한 답이 없으면 null. 파일 모양이 틀리면 오류를 낸다
  static AiAnswer? fromJson(Object? file, int noticeId) {
    final notices = file is Map ? file['notices'] : null;
    if (notices is! Map) throw const FormatException('notices가 없습니다');
    final answer = notices['$noticeId'];
    if (answer is! Map) return null;
    final candidates = answer['candidates'];
    final notes = answer['notes'];
    return AiAnswer(
      candidates: [
        if (candidates is List)
          for (final c in candidates)
            if (c is Map && readText(c, 'label').isNotEmpty)
              AiCandidate(
                label: readText(c, 'label'),
                evidence: readText(c, 'evidence'),
                confidence: readText(c, 'confidence'),
                note: readText(c, 'note'),
              ),
      ],
      notes: [
        if (notes is List)
          for (final n in notes)
            if (n is String) n,
      ],
    );
  }
}
