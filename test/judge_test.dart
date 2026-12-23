// 판정 규칙 테스트 — 판정이 틀리면 지원할 기회를 놓치므로 경계값과 비운 칸을 고정해 둔다.
// 공지와 조건은 시드와 같은 데모 데이터를 쓴다. 내 조건은 지어낸 값이다.
import 'package:final_starter/data/memory_notice_repository.dart';
import 'package:final_starter/logic/judge.dart';
import 'package:final_starter/models/condition.dart';
import 'package:final_starter/models/detail.dart';
import 'package:final_starter/models/notice.dart';
import 'package:final_starter/models/profile.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 12, 21);

/// 예시 프로필에서 몇 칸만 바꾼다. 비우려면 blank에 칸 이름을 넣는다
Profile _profile({
  String major = '응용정보공학',
  int semesters = 4,
  num gpa = 3.2,
  int toefl = 90,
  Set<String> blank = const {},
}) => Profile(
  major: major,
  semesters: blank.contains('semesters') ? null : semesters,
  gpa: blank.contains('gpa') ? null : gpa,
  credits: blank.contains('credits') ? null : 18,
  toefl: blank.contains('toefl') ? null : toefl,
  korean: blank.contains('korean') ? null : true,
);

const _allBlank = {'semesters', 'gpa', 'credits', 'toefl', 'korean'};

Detail? _detail(int id) => demoDetails.where((d) => d.id == id).firstOrNull;

Judgement _judge(int id, [Profile? profile, DateTime? today]) => judge(
  demoNotices.firstWhere((n) => n.id == id),
  _detail(id),
  demoConditions,
  profile ?? _profile(),
  today ?? _today,
);

/// 여러 공지의 판정을 한 번에
Map<int, Verdict> _verdicts(Profile profile, List<int> ids) => {
  for (final id in ids) id: _judge(id, profile).verdict,
};

/// 지어낸 공지 1번에 조건을 붙여 판정한다
Judgement _judgeWith(List<Condition> conditions, [Profile? profile]) => judge(
  const Notice(id: 1),
  const Detail(id: 1),
  conditions,
  profile ?? _profile(),
  _today,
);

void main() {
  group('예시 프로필', () {
    test('공지 6건의 판정', () {
      expect(_verdicts(_profile(), [2264, 2261, 2258, 2250, 2253, 2265]), {
        2264: Verdict.ok,
        2261: Verdict.ok,
        2258: Verdict.ok,
        2250: Verdict.check,
        2253: Verdict.closed,
        2265: Verdict.all,
      });
    });

    test('이유 한 줄', () {
      expect(_judge(2264).reason, '학기·평점·TOEFL 충족');
      expect(_judge(2250).reason, '확인 2개 · 직전 학기 성적 백분위 70점 이상·만 40세 미만');
      expect(_judge(2253).reason, '접수 12/15 마감');
      expect(_judge(2265).reason, '지원 자격 제한 없음');
    });

    test('조건 줄: 조건 문장과 내 값이 같이 나온다', () {
      final rows = _judge(2264).rows;
      expect(rows.map((r) => r.label).first, 'GLC 소속 · 최소 2개 학기 수료');
      expect(rows.map((r) => r.mine), [
        '내 이수 4학기',
        '내 평점 3.2',
        '내 TOEFL 90',
        '예상 졸업 2029년 2월 (8학기 기준)',
      ]);
      expect(rows.map((r) => r.met), everyElement(Met.yes));
    });
  });

  group('전공 홈페이지 공지', () {
    test('바이오생활공학 실습 안내는 응용정보공학 학생에게 다른 전공', () {
      expect(_judge(3487952).verdict, Verdict.other);
      final bio = _judge(3487952, _profile(major: '바이오생활공학'));
      expect(bio.verdict, Verdict.info);
    });

    test('전공이 적혀 있지 않은 공모전 · 특강은 다른 전공으로 막지 않는다', () {
      final open = demoNotices.where(
        (n) => !{'연세대', 'GLC'}.contains(n.source) && n.majors.isEmpty,
      );
      expect(open, isNotEmpty);
      expect(
        open.map((n) => _judge(n.id).verdict),
        isNot(contains(Verdict.other)),
      );
    });

    test('2486502는 12/23에 오늘 마감 · 확인 필요, 다음 날은 마감', () {
      final day = DateTime(2026, 12, 23);
      expect(_judge(2486502, null, day).verdict, Verdict.check);
      final notice = demoNotices.firstWhere((n) => n.id == 2486502);
      expect(dDayOf(notice, _detail(2486502), day)?.text, '오늘 마감');
      final next = DateTime(2026, 12, 24);
      expect(_judge(2486502, null, next).verdict, Verdict.closed);
    });
  });

  group('경계값', () {
    test('평점 2.7은 미해당, 2.8은 정확히 지원 가능', () {
      final low = _judge(2264, _profile(gpa: 2.7));
      expect(low.verdict, Verdict.no);
      expect(low.reason, '평점 2.8 이상 필요');
      expect(_judge(2264, _profile(gpa: 2.8)).verdict, Verdict.ok);
    });

    test('6학기는 2028년 2월 졸업 예정이라 2264 미해당', () {
      final j = _judge(2264, _profile(semesters: 6));
      expect(j.verdict, Verdict.no);
      expect(j.reason, '2028년 2월 졸업 예정자 제외');
    });

    test('max도 경계값을 포함한다: 2258은 6학기까지 가능, 7학기는 미해당', () {
      expect(_judge(2258, _profile(semesters: 6)).verdict, Verdict.ok);
      final over = _judge(2258, _profile(semesters: 7));
      expect((over.verdict, over.reason), (Verdict.no, '이수 6학기까지만'));
    });

    test('마감 날짜 당일까지는 마감이 아니다', () {
      Verdict on(int day) => judge(
        demoNotices.firstWhere((n) => n.id == 2253),
        _detail(2253),
        demoConditions,
        _profile(),
        DateTime(2026, 12, day, 23, 59),
      ).verdict;
      expect(on(15), isNot(Verdict.closed));
      expect(on(16), Verdict.closed);
    });

    test('1학기만 이수하면 2258 · 2261 · 2250 미해당', () {
      expect(
        _verdicts(_profile(semesters: 1), [2258, 2261, 2250]).values,
        everyElement(Verdict.no),
      );
    });
  });

  group('전공', () {
    test('문화미디어는 2261 미해당', () {
      final j = _judge(2261, _profile(major: '문화미디어'));
      expect((j.verdict, j.reason), (Verdict.no, '응용정보공학 전공만'));
    });

    test('배정 전이면 2258 · 2261 미해당', () {
      expect(
        _verdicts(_profile(major: ''), [2258, 2261]).values,
        everyElement(Verdict.no),
      );
    });

    test('전공 공지: 내 전공과 다르면 다른 전공, 같으면 조건 미정리', () {
      const notice = Notice(id: 2252, majors: '바이오생활공학');
      Judgement of(String major) =>
          judge(notice, null, demoConditions, _profile(major: major), _today);

      final other = of('응용정보공학');
      expect((other.verdict, other.reason), (Verdict.other, '바이오생활공학 공지'));
      expect(of('바이오생활공학').verdict, Verdict.raw);
      expect(of('').verdict, Verdict.other); // 배정 전
    });
  });

  group('비운 칸은 미해당이 아니라 확인 필요', () {
    test('TOEFL 비움 → 2264 확인 필요', () {
      final j = _judge(2264, _profile(blank: {'toefl'}));
      expect((j.verdict, j.reason), (Verdict.check, '확인 1개 · TOEFL 비움'));
      expect(j.rows[2].mine, contains('비워 뒀어요'));
    });

    test('이수 학기 비움 → 2264 · 2261 · 2258 · 2250 확인 필요', () {
      final p = _profile(blank: {'semesters'});
      expect(
        _verdicts(p, [2264, 2261, 2258, 2250]).values,
        everyElement(Verdict.check),
      );
      // 2264는 두 조건이 이수 학기를 쓰지만 같은 문구는 한 번만 나온다
      expect(_judge(2264, p).reason, '확인 2개 · 이수 학기 비움');
    });

    test('전공만 넣고 나머지를 모두 비우면, 비운 칸 때문에 미해당이 되는 공지는 0건', () {
      final p = _profile(blank: _allBlank);
      final verdicts = _verdicts(p, [for (final n in demoNotices) n.id]);
      expect(verdicts.length, 80);
      // 남는 5건은 비운 칸 때문이 아니다
      expect(verdicts.keys.where((id) => verdicts[id] == Verdict.no).toSet(), {
        1945040, 1945071, // 글로벌인재대학 제외
        2263, 2254, // 교원 채용
        2247, // 이미 전공이 배정됨
      });
    });

    test('비운 칸이 있어도 미충족이 하나라도 있으면 미해당', () {
      final j = _judge(2264, _profile(gpa: 2.7, blank: {'toefl'}));
      expect(j.verdict, Verdict.no);
    });
  });

  group('다른 어학 성적으로 대신할 수 있으면 미해당이 아니라 확인 필요', () {
    test('TOEFL 70 → 2264 확인 필요 (JLPT N2가 있으면 지원할 수 있다)', () {
      final j = _judge(2264, _profile(toefl: 70));
      expect((j.verdict, j.reason), (Verdict.check, '확인 1개 · JLPT 확인'));
      expect(j.rows[2].label, 'TOEFL iBT 79점 이상 (또는 JLPT N2 이상)');
      expect(j.rows[2].mine, '내 TOEFL 70 · JLPT N2 이상이면 가능');
    });

    test('TOEFL 78은 확인 필요, 79와 90은 지원 가능', () {
      Verdict at(int toefl) => _judge(2264, _profile(toefl: toefl)).verdict;
      expect([at(78), at(79), at(90)], [Verdict.check, Verdict.ok, Verdict.ok]);
    });

    test('TOEFL이 되든 모자라든 평점 2.7이면 미해당', () {
      for (final toefl in [90, 70]) {
        final j = _judge(2264, _profile(toefl: toefl, gpa: 2.7));
        expect((j.verdict, j.reason), (Verdict.no, '평점 2.8 이상 필요'));
      }
    });

    test('대신할 성적이 적혀 있지 않으면 미충족 그대로', () {
      for (final value in [null, '']) {
        final j = _judgeWith([
          Condition(id: 1, noticeId: 1, field: 'toefl', min: 79, value: value),
        ], _profile(toefl: 70));
        expect((j.verdict, j.reason), (Verdict.no, 'TOEFL 79 이상 필요'));
        expect(j.rows.single.mine, '내 TOEFL 70');
      }
    });
  });

  group('정리가 덜 됐거나 이상한 데이터', () {
    test('/details에 없는 공지는 조건 미정리', () {
      final j = judge(
        const Notice(id: 9999),
        null,
        demoConditions,
        _profile(),
        _today,
      );
      expect((j.verdict, j.reason), (Verdict.raw, '원문에서 조건 확인'));
    });

    test('/details만 있고 조건이 한 줄도 없으면 지원 가능이 아니라 조건 미정리', () {
      expect(_judgeWith(const []).verdict, Verdict.raw);
    });

    test('모르는 칸 이름 · 기준 없는 숫자 조건은 확인 필요', () {
      for (final c in const [
        Condition(id: 1, noticeId: 1, field: 'height', min: 1, label: '키'),
        Condition(id: 1, noticeId: 1, field: 'gpa', label: '평점'),
        Condition(id: 1, noticeId: 1, field: 'korean', label: '국적'),
      ]) {
        expect(_judgeWith([c]).verdict, Verdict.check, reason: c.field);
      }
    });

    test('8학기를 마치면 졸업 시기를 단정하지 않고 확인 필요', () {
      final j = _judge(2264, _profile(semesters: 8));
      expect((j.verdict, j.reason), (Verdict.check, '확인 1개 · 졸업 시기'));
    });
  });

  group('연세대 공식 장학금 (오늘 = 2026-12-23)', () {
    final today = DateTime(2026, 12, 23);

    test('예시 프로필(4학기 · 평점 3.2)의 판정', () {
      Verdict of(int id) => _judge(id, null, today).verdict;
      expect(
        {
          for (final id in [1945040, 1945071, 1945085, 1945061, 1945054])
            id: of(id),
        },
        {
          1945040: Verdict.no,
          1945071: Verdict.no,
          1945085: Verdict.no,
          1945061: Verdict.no,
          1945054: Verdict.check,
        },
      );
    });

    test('글로벌인재대학 제외: 다른 조건을 다 채워도 미해당이고, 내 소속을 보여 준다', () {
      final j = _judge(1945040, null, today);
      expect((j.verdict, j.reason), (Verdict.no, '글로벌인재대학은 대상 아님'));
      expect(j.rows.first.mine, '내 소속 글로벌인재대학');
      expect(j.rows.skip(1).map((r) => r.met), everyElement(Met.yes));
    });

    test('2학기를 마친 평점 3.5 학생: 1945085 · 1945061 확인 필요', () {
      final p = _profile(semesters: 2, gpa: 3.5);
      expect(_judge(1945085, p, today).verdict, Verdict.check);
      expect(_judge(1945061, p, today).verdict, Verdict.check);
    });
  });

  group('안내 · 교원 채용 · 전공 배정 전 (오늘 = 2026-12-23)', () {
    final today = DateTime(2026, 12, 23);

    test('예시 프로필의 판정과 이유', () {
      (Verdict, String) of(int id) {
        final j = _judge(id, null, today);
        return (j.verdict, j.reason);
      }

      const raw = (Verdict.raw, '원문에서 조건 확인');
      expect(of(1945058), (Verdict.info, '신청 없이 확인하는 공지'));
      expect(of(2263), (Verdict.no, '교원 채용 공고')); // 국제통상 채용이어도 미해당
      expect(of(2247), (Verdict.no, '이미 전공이 배정됨'));
      expect(of(1945044).$1, Verdict.check);
      expect(of(1945045).$1, Verdict.no);
      expect(of(1945086).$1, Verdict.all);
      expect(of(1944832), (Verdict.closed, '접수 12/14 마감'));
      expect(of(2259), raw);
      expect(of(2251), raw);
    });

    test('2247: 전공 배정 전이고 2학기를 마쳤으면 지원 가능', () {
      expect(_judge(2247, _profile(major: ''), today).verdict, Verdict.ok);
      final one = _judge(2247, _profile(major: '', semesters: 1), today);
      expect((one.verdict, one.reason), (Verdict.no, '이수 2학기 이상 필요'));
    });

    test('안내 공지도 다른 전공 것이거나 행사가 끝났으면 그 판정이 먼저다', () {
      Verdict of(Notice n) =>
          judge(n, null, const [], _profile(), today).verdict;
      const info = NoticeKind.info;
      expect(of(const Notice(id: 1, kind: info)), Verdict.info);
      expect(
        of(const Notice(id: 1, kind: info, majors: '국제통상')),
        Verdict.other,
      );
      expect(
        of(const Notice(id: 1, kind: info, eventEnd: '2026-12-22')),
        Verdict.closed,
      );
    });
  });

  group('조건을 정리하지 않은 공지의 마감', () {
    (Verdict, String) on(Notice notice, int day) {
      final j = judge(
        notice,
        null,
        const [],
        _profile(),
        DateTime(2026, 12, day, 23, 59),
      );
      return (j.verdict, j.reason);
    }

    const raw = (Verdict.raw, '원문에서 조건 확인');

    test('접수 마감: 당일까지는 조건 미정리, 다음 날부터 마감', () {
      const notice = Notice(id: 1, end: '2026-12-17');
      expect(on(notice, 17), raw);
      expect(on(notice, 18), (Verdict.closed, '접수 12/17 마감'));
    });

    test('행사 끝나는 날: 당일까지는 조건 미정리, 다음 날부터 마감', () {
      const notice = Notice(id: 1, eventEnd: '2026-12-16');
      expect(on(notice, 16), raw);
      expect(on(notice, 17), (Verdict.closed, '행사 12/16 종료'));
    });

    test('날짜를 모르면 마감이라고 하지 않는다', () {
      expect(on(const Notice(id: 1), 31), raw);
    });
  });

  test('국적 조건: 외국 국적이면 2250 미해당', () {
    final j = _judge(
      2250,
      const Profile(major: '국제통상', semesters: 4, credits: 18, korean: false),
    );
    expect((j.verdict, j.reason), (Verdict.no, '대한민국 국적만'));
  });

  test('예상 졸업: 8학기 기준으로 남은 학기를 센다', () {
    expect(
      [for (var s = 0; s <= 8; s++) expectedGraduation(s)],
      [
        '2031-02', '2030-08', '2030-02', '2029-08', '2029-02', //
        '2028-08', '2028-02', '2027-08', null,
      ],
    );
  });

  test('D-day: 시작 전이면 시작 날도 알려 주고, 남은 날은 마감 기준으로 센다', () {
    (String, int?)? on(int id, int month, int day) {
      final notice = demoNotices.firstWhere((n) => n.id == id);
      final d = dDayOf(notice, _detail(id), DateTime(2026, month, day, 18));
      return d == null ? null : (d.text, d.daysLeft);
    }

    expect(on(2261, 12, 21), ('내일 시작 · 마감 D-7', 7));
    expect(on(2264, 12, 21), ('12/28 시작 · 마감 D-14', 14));
    expect(on(2261, 12, 22), ('D-6', 6)); // 시작한 날부터는 마감만
    expect(on(2261, 12, 28), ('오늘 마감', 0));
    expect(on(2261, 12, 29), ('마감', -1));
    expect(on(2265, 12, 21), isNull); // 원문에 날짜가 없는 공지
    expect(dDayOf(const Notice(id: 1), null, _today), isNull);
    // 조건을 정리하지 않은 공지는 목록에 적힌 기간으로 계산한다
    expect(on(1945059, 12, 23), ('1/6 시작 · 마감 D-23', 23));
    expect(on(1945043, 12, 23), ('D-5', 5));
  });

  test('안 되는 공지 = 미해당 · 마감 · 다른 전공 (안내는 아니다)', () {
    expect(Verdict.values.where((v) => v.isBlocked), {
      Verdict.no,
      Verdict.closed,
      Verdict.other,
    });
  });

  test('평점은 소수 첫째 자리까지 늘 보여 준다', () {
    expect([gpaText(3), gpaText(3.2), gpaText(3.25)], ['3.0', '3.2', '3.25']);
  });
}
