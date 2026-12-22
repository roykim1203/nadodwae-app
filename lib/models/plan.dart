// 데이터 모양 — server/db.json의 "plans" 한 항목 (지원 예정에 담은 공지)
import 'json_read.dart';

class Plan {
  const Plan({required this.id, required this.noticeId});

  final int id; // 빼기(DELETE /plans/{id})에 쓰는 번호
  final int noticeId;

  static Plan? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = readId(json, 'id');
    final noticeId = readId(json, 'noticeId');
    return id == null || noticeId == null
        ? null
        : Plan(id: id, noticeId: noticeId);
  }
}
