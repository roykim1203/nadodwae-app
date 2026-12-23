// 기기 기능 — 아이폰 쪽 코드(ios/Runner/AppDelegate.swift)와 이야기하는 곳은 여기뿐이다.
// 새 패키지 없이 Flutter 기본 기능인 MethodChannel로 부른다.
// 아이폰이 아니거나 채널이 없으면 앱을 멈추지 않고 "지원하지 않음"(null · false)을 돌려준다.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'web_open_stub.dart' if (dart.library.js_interop) 'web_open_web.dart';

class DeviceBridge {
  /// [isIphone]은 테스트에서만 준다
  DeviceBridge({bool? isIphone})
    : isIphone =
          isIphone ?? (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  /// 아이폰 앱인가. 아이폰 전용 기능을 보일지 정할 때 화면도 이 값을 본다
  final bool isIphone;

  static const _channel = MethodChannel('nadodwae/device');

  /// 원문을 브라우저로 연다. 열지 못했으면 false. https 주소만 연다
  Future<bool> openUrl(String url) async {
    if (!isHttps(url)) return false;
    // 브라우저가 누른 순간에만 새 탭을 허락하므로 기다리지 않고 바로 연다
    if (kIsWeb && !isIphone) return openInNewTab(url);
    return await _call<bool>('openUrl', {'url': url}) ?? false;
  }

  /// 휴대폰에 저장해 둔 글자. 없으면 null
  Future<String?> loadState() => _call<String>('loadState');

  /// 휴대폰에 글자를 저장한다. null이면 저장한 것을 지운다
  Future<void> saveState(String? json) =>
      _call<void>('saveState', {'json': json});

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    if (!isIphone) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // 채널이 없는 예전 빌드
    } on PlatformException catch (e) {
      debugPrint('기기 기능 $method 실패: ${e.code}');
      return null;
    }
  }
}

bool isHttps(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}
