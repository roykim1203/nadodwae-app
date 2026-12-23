// 서버 JSON에서 값을 안전하게 꺼내는 도우미 — 형식이 틀려도 앱을 멈추지 않는다.

/// 글자 칸. 없거나 글자가 아니면 ""
String readText(Map json, String key) {
  final value = json[key];
  return value is String ? value : '';
}

/// 숫자 칸. 없거나 숫자가 아니면 null
num? readNumber(Map json, String key) {
  final value = json[key];
  return value is num ? value : null;
}

/// 번호 칸. 숫자 · 문자 번호를 모두 받고, 없으면 null
int? readId(Map json, String key) => int.tryParse('${json[key]}');

/// 날짜 칸. YYYY-MM-DD가 아니면 ""
String readDate(Map json, String key) {
  final value = readText(json, key);
  return _ymd.hasMatch(value) ? value : '';
}

/// 글자 목록. 없거나 목록이 아니면 빈 목록, 글자가 아닌 줄은 뺀다
List<String> readTexts(Map json, String key) {
  final value = json[key];
  return [
    if (value is List)
      for (final v in value)
        if (v is String && v.isNotEmpty) v,
  ];
}

final _ymd = RegExp(r'^\d{4}-\d{2}-\d{2}$');
