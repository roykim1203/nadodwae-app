// 서버 주소는 이 파일 한 곳에서만 정한다. (다른 파일에 주소를 쓰지 않는다)
//
// 실행 대상별 주소
//   Chrome(웹) · macOS · iOS 시뮬레이터 → http://localhost:3000
//   Android 에뮬레이터                   → http://10.0.2.2:3000 (에뮬레이터의 localhost는 에뮬레이터 자신)
//   실기기(폰)                           → http://<PC IP>:3000 (같은 Wi-Fi, PC IP: macOS `ipconfig getifaddr en0`)
//
// 코드를 고치지 않고 바꾸기:
//   flutter run --dart-define=API_BASE=http://192.168.0.10:3000
import 'package:flutter/foundation.dart';

const _apiBaseFromDefine = String.fromEnvironment('API_BASE');

/// json-server 주소. --dart-define이 있으면 그것을, 없으면 플랫폼별 기본값을 쓴다.
String get apiBase {
  if (_apiBaseFromDefine.isNotEmpty) return _apiBaseFromDefine;
  // Android 에뮬레이터는 PC의 localhost를 10.0.2.2로 본다
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000';
  }
  return 'http://localhost:3000';
}

/// 서버 없이 도는 데모 모드. GitHub Pages 데모 사이트가 이 값을 켜고 빌드한다.
/// 예) flutter build web --dart-define=DEMO=true
/// 켜면 json-server 대신 메모리 목록(MemoryNoticeRepository)을 쓴다. 새로고침하면 처음으로 돌아간다.
/// 아이폰 앱에서는 내 조건 · 지원 예정 · 알림 설정만 휴대폰에 저장해서 껐다 켜도 남는다.
/// 수업 기본 실행(json-server)에서는 켜지 않는다.
const demoMode = bool.fromEnvironment('DEMO');

/// 발표·데모용 시작 상태: normal · slow · error · empty
/// 예) flutter run -d chrome --dart-define=DEMO_STATE=error
/// 앱 안에서는 설정 탭의 "시연 도구"에서 바꾼다.
const demoStateFromDefine = String.fromEnvironment('DEMO_STATE');

/// 앱이 켜져 있는 동안 새 공지를 다시 확인하는 주기(초). 기본 5분.
/// 예) 발표 때 짧게: flutter run --dart-define=POLL_SECONDS=10
/// 0처럼 너무 짧은 값이 들어와도 서버에 몰아서 묻지 않게 5초보다 짧아지지 않는다.
const pollSeconds = _pollFromDefine < 5 ? 5 : _pollFromDefine;
const _pollFromDefine = int.fromEnvironment('POLL_SECONDS', defaultValue: 300);

/// 시연 버튼 "새 공지 도착"이 처음 보는 공지로 칠 번호 (교환학생 모집)
const demoArrivalId = 2264;

/// AI 조건 후보의 로딩 시간. 실시간 AI 대신 준비한 답을 5초 로딩 뒤 보여 준다(교수님 가이드 허용).
const aiMockDelay = Duration(seconds: 5);
