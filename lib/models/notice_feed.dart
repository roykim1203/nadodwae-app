// 데이터 모양 — 인터넷에서 받는 최신 공지 자료(feed.json) 한 벌. tool/make_feed.js가 시드에서 만든다.
// 공지 · 정리 · 조건 · 전공만 있고, 내 조건은 들어 있지 않다.
import 'condition.dart';
import 'detail.dart';
import 'major.dart';
import 'notice.dart';

class NoticeFeed {
  const NoticeFeed._(
    this.json,
    this.madeAt,
    this.notices,
    this.details,
    this.conditions,
    this.majors,
  );

  final Object json; // 받은 그대로. 휴대폰에 저장할 때 쓴다
  final DateTime madeAt; // 자료를 만든 때
  final List<Notice> notices;
  final List<Detail> details;
  final List<Condition> conditions;
  final List<Major> majors;

  /// 비었거나 모양이 틀리면 null. 일부만 읽으면 조건이 빠진 채 판정할 수 있어서, 하나라도 틀리면 모두 버린다
  static NoticeFeed? fromJson(Object? json) {
    if (json is! Map) return null;
    final madeAt = DateTime.tryParse('${json['madeAt']}');
    final notices = _list(json['notices'], Notice.fromJson);
    final details = _list(json['details'], Detail.fromJson);
    final conditions = _list(json['conditions'], Condition.fromJson);
    final majors = _list(json['majors'], Major.fromJson);
    if (madeAt == null ||
        notices == null ||
        notices.any((n) => n.title.isEmpty || n.date.isEmpty) ||
        details == null ||
        conditions == null ||
        majors == null) {
      return null;
    }
    return NoticeFeed._(json, madeAt, notices, details, conditions, majors);
  }

  static List<T>? _list<T extends Object>(
    Object? json,
    T? Function(Object?) read,
  ) {
    if (json is! List || json.isEmpty) return null;
    final items = [for (final item in json) ?read(item)];
    return items.length == json.length ? items : null;
  }
}
