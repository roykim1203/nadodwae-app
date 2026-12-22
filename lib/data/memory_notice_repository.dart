// 메모리 Repository — 서버 없이 도는 데모 모드(--dart-define=DEMO=true)용.
// 수업 과제의 "json-server에서 읽고 쓰기"는 HttpNoticeRepository로 한다. 이 파일은 데모 전용이다.
// 데이터는 시드와 같은 demo_data.dart에 있다.
import '../models/alert_settings.dart';
import '../models/condition.dart';
import '../models/detail.dart';
import '../models/major.dart';
import '../models/notice.dart';
import '../models/plan.dart';
import '../models/profile.dart';
import 'demo_data.dart';
import 'notice_repository.dart';

export 'demo_data.dart';

class MemoryNoticeRepository implements NoticeRepository {
  // 진짜 서버처럼 조금 기다린다 → 로딩 상태가 잠깐 보인다
  static const _latency = Duration(milliseconds: 400);

  /// 복사본을 준다 (화면이 원본을 직접 못 바꾸게)
  Future<List<T>> _copy<T>(List<T> items) =>
      Future.delayed(_latency, () => List.of(items));

  @override
  Future<List<Notice>> fetchNotices() => _copy(demoNotices);

  @override
  Future<List<Detail>> fetchDetails() => _copy(demoDetails);

  @override
  Future<List<Condition>> fetchConditions() => _copy(demoConditions);

  @override
  Future<List<Major>> fetchMajors() => _copy(demoMajors);

  Profile _profile = demoProfile; // 저장하면 메모리에서만 바뀐다 (새로고침하면 처음으로)

  @override
  Future<Profile> fetchProfile() => Future.delayed(_latency, () => _profile);

  @override
  Future<Profile> saveProfile(Profile profile) =>
      Future.delayed(_latency, () => _profile = profile);

  AlertSettings _settings = const AlertSettings();

  @override
  Future<AlertSettings> fetchSettings() =>
      Future.delayed(_latency, () => _settings);

  @override
  Future<AlertSettings> saveSettings(AlertSettings settings) =>
      Future.delayed(_latency, () => _settings = settings);

  final _plans = <Plan>[]; // 지원 예정도 메모리에만 둔다
  int _nextPlanId = 1;

  @override
  Future<List<Plan>> fetchPlans() => _copy(_plans);

  @override
  Future<Plan> addPlan(int noticeId) => Future.delayed(_latency, () {
    final plan = Plan(id: _nextPlanId++, noticeId: noticeId);
    _plans.add(plan);
    return plan;
  });

  @override
  Future<void> removePlan(int id) =>
      Future.delayed(_latency, () => _plans.removeWhere((p) => p.id == id));
}
