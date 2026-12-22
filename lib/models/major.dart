// 데이터 모양 — server/db.json의 "majors" 한 항목 (내 조건에서 고를 전공 5개)
import 'json_read.dart';

class Major {
  const Major({required this.id, required this.name});

  final int id;
  final String name;

  static Major? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = readId(json, 'id');
    final name = readText(json, 'name');
    return id == null || name.isEmpty ? null : Major(id: id, name: name);
  }
}
