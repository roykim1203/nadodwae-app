// 데이터 모양 — server/db.json의 "notices" 한 항목.
// 수집 스크립트(server/collect.js)가 넣는 값이라 앱은 읽기만 한다. (toJson이 없는 이유)

class Notice {
  const Notice({
    required this.id,
    this.title = '',
    this.category = '',
    this.date = '',
    this.link = '',
    this.majors = '',
  });

  /// 게시판 공지 번호. /details · /conditions · /plans가 이 번호로 공지를 찾는다
  final int id;
  final String title;
  final String category; // 일반 · 학사 · 장학 · 취업 · 채용 (못 찾으면 기타)
  final String date; // YYYY-MM-DD
  final String link; // 원문 주소
  final String majors; // 전공 공지면 전공 이름, GLC 전체면 빈 문자열

  /// 화면에 보일 제목. 제목을 읽지 못한 공지도 빈 카드로 보이지 않게 한다
  String get titleOrPlaceholder => title.isEmpty ? '(제목 없음)' : title;

  /// 서버 JSON(Map) → Notice. 글자 칸은 없거나 형식이 틀리면 ""로 둔다 (앱을 멈추지 않게).
  /// 번호가 없으면 어떤 공지인지 알 수 없으므로 null을 돌려주고 목록에서 뺀다.
  static Notice? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = int.tryParse('${json['id']}'); // 숫자 · 문자 번호 모두 받는다
    if (id == null) return null;

    String text(String key) {
      final value = json[key];
      return value is String ? value : '';
    }

    final date = text('date');
    return Notice(
      id: id,
      title: text('title'),
      category: text('category'),
      date: _ymd.hasMatch(date) ? date : '',
      link: text('link'),
      majors: text('majors'),
    );
  }

  static final _ymd = RegExp(r'^\d{4}-\d{2}-\d{2}$');
}
