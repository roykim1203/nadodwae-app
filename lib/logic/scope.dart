// 공지 나누기 — 목록 맨 위 4칸이 어떤 공지를 보여 줄지 정하는 순수 함수.
import '../models/condition.dart';
import '../models/notice.dart';

/// 목록 맨 위 4칸 (왼쪽부터)
enum NoticeScope {
  all('전체'),
  yonsei('연세대'),
  glc('GLC'),
  major('내 전공');

  const NoticeScope(this.label);
  final String label;
}

/// 이 칸에서 보여 줄 공지인가. [major]는 내 전공(배정 전이면 "")
bool inScope(
  NoticeScope scope,
  Notice notice,
  List<Condition> conditions,
  String major,
) => switch (scope) {
  NoticeScope.all => true,
  NoticeScope.yonsei => notice.source == '연세대',
  NoticeScope.glc => notice.source == 'GLC',
  NoticeScope.major => isForMajor(notice, conditions, major),
};

/// 내 전공 공지: 전공 홈페이지에 올라왔거나, 전공 공지이거나, 그 전공만 지원할 수 있는 공지
bool isForMajor(Notice notice, List<Condition> conditions, String major) =>
    major.isNotEmpty &&
    (notice.source == major ||
        notice.majors == major ||
        conditions.any(
          (c) =>
              c.noticeId == notice.id &&
              c.field == 'majorIn' &&
              c.value == major,
        ));
