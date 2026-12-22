// 신청 기간 — 목록의 공지(Notice)와 정리한 값(Detail)이 같이 쓴다.

/// 시작 · 마감 YYYY-MM-DD. 원문에 없으면 ""
typedef Period = ({String start, String end});

/// 요일을 붙인 기간 (예: 12/28(월) ~ 1/4(월)). 날짜가 둘 다 없으면 ""
String periodText(Period p) => p.start.isEmpty && p.end.isEmpty
    ? ''
    : '${_dayText(p.start)} ~ ${_dayText(p.end)}'.trim();

String _dayText(String ymd) {
  final day = DateTime.tryParse(ymd);
  if (day == null) return '';
  return '${day.month}/${day.day}(${'월화수목금토일'[day.weekday - 1]})';
}
