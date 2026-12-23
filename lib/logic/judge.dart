// 판정 규칙 — 공지의 조건과 내 조건을 맞춰 보는 순수 함수.
// 화면 · 서버 · 시계를 모른다(오늘 날짜도 받아서 쓴다). 그래서 같은 값을 넣으면 늘 같은 답이 나온다.
// 원칙: 모르는 것(비워 둔 칸 · 앱이 비교할 수 없는 조건)은 "미해당"이 아니라 "확인 필요"다.
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/notice.dart';
import '../models/period.dart';
import '../models/profile.dart';

/// 판정 종류 8개. 글자는 배지에 그대로 쓴다 (docs/design.md 4절)
enum Verdict {
  ok('지원 가능'),
  check('확인 필요'),
  no('미해당'),
  all('누구나'),
  closed('마감'),
  raw('조건 미정리'),
  other('다른 전공'),
  info('안내');

  const Verdict(this.label);
  final String label;

  /// "안 되는 공지"(안내는 아니다) — 목록의 묶음(logic/groups.dart)과 알림에서 빼기가 이 같은 규칙을 쓴다
  bool get isBlocked => this == no || this == closed || this == other;
}

/// 조건 한 줄의 결과
enum Met {
  yes('충족'),
  no('미충족'),
  unknown('확인 필요');

  const Met(this.label);
  final String label;
}

/// 조건 한 줄: 조건 문장 · 결과 · 내 값
class ConditionRow {
  const ConditionRow({
    required this.label,
    required this.met,
    required this.mine,
    required this.short,
  });

  final String label; // 조건 문장 (예: 전 학년 평점 2.8/4.3 이상)
  final Met met;
  final String mine; // 내 값 (예: 내 평점 3.2 · 평점을 비워 뒀어요)
  final String short; // 판정 이유에 쓰는 짧은 말 (예: 평점 2.8 이상 필요 · 평점 비움)
}

/// 공지 하나의 판정 결과
class Judgement {
  const Judgement(this.verdict, this.reason, this.rows);

  final Verdict verdict;
  final String reason; // 이유 한 줄
  final List<ConditionRow> rows;

  /// 배지 옆에 보일 이유. 안내는 지원할 수 있는지 가리는 공지가 아니라서 배지로 충분하다
  String get shownReason => verdict == Verdict.info ? '' : reason;
}

/// 내 조건을 저장한 뒤 판정이 바뀐 공지 하나
class VerdictChange {
  const VerdictChange(this.notice, {required this.from, required this.to});

  final Notice notice;
  final Verdict from; // 이전 판정
  final Verdict to; // 새 판정
}

/// 공지 하나를 내 조건으로 판정한다. [conditions]에는 다른 공지의 조건이 섞여 있어도 된다.
Judgement judge(
  Notice notice,
  Detail? detail,
  List<Condition> conditions,
  Profile profile,
  DateTime today,
) {
  final mine = conditions.where((c) => c.noticeId == notice.id).toList();
  final rows = [for (final c in mine) _checkCondition(c, profile)];

  final isStaff = notice.kind == NoticeKind.staff;

  // ① 다른 전공 공지. 교원 채용은 어느 전공 학생도 지원하지 않으므로 전공으로 가르지 않는다
  if (!isStaff && notice.majors.isNotEmpty && notice.majors != profile.major) {
    return Judgement(Verdict.other, '${notice.majors} 공지', rows);
  }
  // ② 신청이나 행사가 끝난 공지 (당일까지는 끝난 것이 아니다)
  final end = periodOf(notice, detail).end;
  if (_isPast(end, today)) {
    return Judgement(Verdict.closed, '접수 ${_monthDay(end)} 마감', rows);
  }
  if (eventEnded(notice, today)) {
    final day = _monthDay(notice.eventEnd);
    return Judgement(Verdict.closed, '행사 $day 종료', rows);
  }
  // ③ 교원 채용 공고
  if (isStaff) return Judgement(Verdict.no, '교원 채용 공고', rows);
  // ④ 신청하는 공지가 아니라 학교가 알리는 안내
  if (notice.kind == NoticeKind.info) {
    return Judgement(Verdict.info, '신청 없이 확인하는 공지', rows);
  }
  // ⑤ 아직 조건을 정리하지 않은 공지
  const raw = Judgement(Verdict.raw, '원문에서 조건 확인', []);
  if (detail == null) return raw;
  // ⑥ 자격 제한이 없는 공지
  if (detail.openToAll) {
    return Judgement(Verdict.all, '지원 자격 제한 없음', rows);
  }
  // 조건이 한 줄도 없으면 맞춰 본 것이 없으므로 "지원 가능"이라고 하지 않는다
  if (rows.isEmpty) return raw;

  // ⑦ 조건마다 충족 · 미충족 · 확인 필요
  final unmet = rows.where((r) => r.met == Met.no);
  if (unmet.isNotEmpty) return Judgement(Verdict.no, unmet.first.short, rows);

  final unknown = rows.where((r) => r.met == Met.unknown);
  if (unknown.isNotEmpty) {
    // 같은 칸을 두 조건이 쓰면 같은 문구가 나오므로 한 번만 적는다
    final shorts = {for (final r in unknown) r.short}.join('·');
    return Judgement(Verdict.check, '확인 ${unknown.length}개 · $shorts', rows);
  }

  final fields = {for (final c in mine) _fieldName(c.field)}.join('·');
  return Judgement(Verdict.ok, '$fields 충족', rows);
}

/// 조건 한 줄을 내 값과 맞춰 본다
ConditionRow _checkCondition(Condition c, Profile p) {
  ConditionRow row(Met met, String mine, String short) =>
      ConditionRow(label: c.label, met: met, mine: mine, short: short);
  ConditionRow result(bool met, String mine, String need) =>
      row(met ? Met.yes : Met.no, mine, need);
  // 비워 둔 칸은 미충족이 아니라 확인 필요
  ConditionRow blank(String what, String short) =>
      row(Met.unknown, '$what 비워 뒀어요', '$short 비움');
  // 앱이 비교할 수 없는 조건
  final unknown = row(Met.unknown, '원문에서 직접 확인해 주세요', c.label);

  // 숫자 조건: min 이상 · max 이하 (둘 다 경계값 포함)
  ConditionRow range(num mine, String Function(num) text) {
    final min = c.min, max = c.max;
    if (min == null && max == null) return unknown;
    final low = min != null && mine < min;
    final high = max != null && mine > max;
    final need = [
      if (min != null && !high) '${text(min)} 이상 필요',
      if (max != null && !low) '${text(max)}까지만',
    ].join(' · ');
    return result(!low && !high, '내 ${text(mine)}', need);
  }

  final value = c.value;
  switch (c.field) {
    case 'semesters':
      final mine = p.semesters;
      if (mine == null) return blank('이수 학기를', '이수 학기');
      return range(mine, (n) => '이수 ${_number(n)}학기');
    case 'gpa':
      final mine = p.gpa;
      if (mine == null) return blank('평점을', '평점');
      return range(mine, (n) => '평점 ${gpaText(n)}');
    case 'credits':
      final mine = p.credits;
      if (mine == null) return blank('직전 학기 학점을', '학점');
      return range(mine, (n) => '직전 학기 ${_number(n)}학점');
    case 'toefl':
      final mine = p.toefl;
      if (mine == null) return blank('TOEFL 점수를', 'TOEFL');
      // 다른 어학 성적으로 대신할 수 있는 공지: 그 성적이 있는지 앱은 모르므로 미충족이라고 하지 않는다
      final min = c.min;
      if (value is String && value.isNotEmpty && min != null && mine < min) {
        final other = value.split(' ').first; // 예: JLPT N2 이상이면 가능 → JLPT
        return row(Met.unknown, '내 TOEFL $mine · $value', '$other 확인');
      }
      return range(mine, (n) => 'TOEFL ${_number(n)}');
    case 'korean' when value is bool:
      final mine = p.korean;
      if (mine == null) return blank('국적을', '국적');
      return result(
        mine == value,
        mine ? '내 국적 대한민국' : '내 국적 외국',
        value ? '대한민국 국적만' : '외국 국적만',
      );
    // 이 앱을 쓰는 학생은 모두 글로벌인재대학 소속이라 내 조건에서 묻지 않는다
    case 'glc' when value is bool:
      return result(value, '내 소속 글로벌인재대학', '글로벌인재대학은 대상 아님');
    // 전공은 필수라 비운 칸이 없다. ""는 "배정 전"이라는 확실한 값이다
    case 'majorAssigned' when value == false:
      return result(p.major.isEmpty, _majorText(p), '이미 전공이 배정됨');
    case 'majorAssigned':
      return result(p.major.isNotEmpty, _majorText(p), '전공 배정 필요');
    case 'majorIn' when value is String:
      return result(p.major == value, _majorText(p), '$value 전공만');
    case 'gradNot' when value is String:
      final semesters = p.semesters;
      if (semesters == null) return blank('이수 학기를', '이수 학기');
      final grad = expectedGraduation(semesters);
      if (grad == null) {
        return row(Met.unknown, '8학기를 마쳐서 졸업 시기를 계산할 수 없어요', '졸업 시기');
      }
      return result(
        grad != value,
        '예상 졸업 ${_yearMonth(grad)} (8학기 기준)',
        '${_yearMonth(value)} 졸업 예정자 제외',
      );
    default:
      return unknown;
  }
}

/// 이 조건이 내 조건의 어느 칸을 쓰나. 앱이 비교할 수 없는 조건이면 null
String? _profileField(String field) => switch (field) {
  'semesters' || 'gradNot' => 'semesters', // 졸업 시기는 이수 학기로 계산한다
  'majorAssigned' || 'majorIn' => 'major',
  'gpa' || 'credits' || 'toefl' || 'korean' => field,
  _ => null,
};

/// 내 조건의 한 칸을 쓰는 공지 수. 한 공지가 두 번 써도 한 번만 센다
int countNoticesUsing(String profileField, List<Condition> conditions) => {
  for (final c in conditions)
    if (_profileField(c.field) == profileField) c.noticeId,
}.length;

/// 예상 졸업 시기 'YYYY-MM' — 8학기 졸업 기준. 이미 8학기를 마쳤으면 null.
/// 남은 학기를 2027년 1학기부터 센다. 마지막 학기가 1학기면 그해 8월, 2학기면 다음 해 2월 졸업.
String? expectedGraduation(int semesters) {
  const firstYear = 2027; // 해가 바뀌면 다음 1학기의 연도로 고친다
  final left = 8 - semesters;
  if (left <= 0) return null;
  final year = firstYear + (left - 1) ~/ 2; // 마지막 학기가 있는 해
  return left.isOdd ? '$year-08' : '${year + 1}-02';
}

/// 마감까지 남은 날 (예: D-7 · 내일 시작 · 마감 D-7)
class DDay {
  const DDay(this.text, {required this.daysLeft});

  final String text;
  final int? daysLeft; // 마감까지 남은 날. 마감일이 없으면 null, 지났으면 음수
}

/// 신청 기간. 원문을 읽고 정리한 값이 먼저고, 없으면 목록의 공지에 적힌 값을 쓴다
Period periodOf(Notice notice, Detail? detail) => (
  start: _firstOf(detail?.start, notice.start),
  end: _firstOf(detail?.end, notice.end),
);

String _firstOf(String? a, String b) => a == null || a.isEmpty ? b : a;

/// 마감까지 남은 날. 마감일이 원문에 없으면 null, 지났으면 음수
int? daysLeftOf(Notice notice, Detail? detail, DateTime today) =>
    _daysUntil(periodOf(notice, detail).end, today);

/// 신청 기간이 원문에 없으면 null
DDay? dDayOf(Notice notice, Detail? detail, DateTime today) {
  final (:start, :end) = periodOf(notice, detail);
  final toStart = _daysUntil(start, today);
  final toEnd = _daysUntil(end, today);
  if (toEnd != null && toEnd < 0) return DDay('마감', daysLeft: toEnd);

  final notStarted = toStart != null && toStart > 0;
  final parts = [
    if (notStarted) toStart == 1 ? '내일 시작' : '${_monthDay(start)} 시작',
    // 시작 날 뒤에 D-day만 쓰면 시작까지 남은 날로 읽힌다
    if (toEnd == 0)
      '오늘 마감'
    else if (toEnd != null)
      '${notStarted ? '마감 ' : ''}D-$toEnd',
  ];
  if (parts.isEmpty) return null;
  return DDay(parts.join(' · '), daysLeft: toEnd);
}

String _number(num n) => n % 1 == 0 ? '${n.toInt()}' : '$n';

String _majorText(Profile p) => p.major.isEmpty ? '전공 배정 전' : '내 전공 ${p.major}';

String _fieldName(String field) => switch (field) {
  'semesters' || 'gradNot' => '학기',
  'gpa' => '평점',
  'credits' => '학점',
  'toefl' => 'TOEFL',
  'korean' => '국적',
  'glc' => '소속',
  _ => '전공',
};

bool _isPast(String ymd, DateTime today) => (_daysUntil(ymd, today) ?? 0) < 0;

/// 행사가 끝난 공지인가 (당일까지는 끝난 것이 아니다)
bool eventEnded(Notice notice, DateTime today) =>
    _isPast(notice.eventEnd, today);

/// 'YYYY-MM-DD'까지 남은 날. 시각과 서머타임에 흔들리지 않게 날짜만 UTC로 바꿔 뺀다
int? _daysUntil(String ymd, DateTime today) {
  final day = DateTime.tryParse(ymd);
  if (day == null) return null;
  return DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
}

/// '2026-12-15' → '12/15'
String _monthDay(String ymd) {
  final day = DateTime.parse(ymd);
  return '${day.month}/${day.day}';
}

/// '2028-02' → '2028년 2월'. 형식이 다르면 그대로 보여 준다
String _yearMonth(String ym) {
  final parts = ym.split('-').map(int.tryParse).toList();
  return parts.length == 2 && !parts.contains(null)
      ? '${parts[0]}년 ${parts[1]}월'
      : ym;
}
