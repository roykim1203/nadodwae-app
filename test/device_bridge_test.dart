// 기기 기능 테스트 — 아이폰 쪽에 무엇을 보내는지, 아이폰이 아니거나 채널이 없어도 멈추지 않는지 확인한다.
import 'package:final_starter/data/device_bridge.dart';
import 'package:final_starter/logic/reminders.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('nadodwae/device');

/// 아이폰 쪽 코드 대신 [answer]를 돌려주고, 받은 부탁을 적어 둔다
List<MethodCall> _mockPhone(Object? Function(MethodCall) answer) {
  final calls = <MethodCall>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    calls.add(call);
    return answer(call);
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  return calls;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('원문 열기: https 주소만 아이폰에 부탁한다', () async {
    final calls = _mockPhone((_) => true);
    final device = DeviceBridge(isIphone: true);
    expect(await device.openUrl('https://example.com/1'), isTrue);
    for (final bad in ['http://example.com', 'javascript:alert(1)', '', '글자']) {
      expect(await device.openUrl(bad), isFalse, reason: bad);
    }
    expect(calls.single.method, 'openUrl');
    expect(calls.single.arguments, {'url': 'https://example.com/1'});
  });

  test('휴대폰에 저장: 글자를 보내고, null이면 지우라고 보낸다', () async {
    final calls = _mockPhone((call) => call.method == 'loadState' ? '값' : null);
    final device = DeviceBridge(isIphone: true);
    await device.saveState('값');
    await device.saveState(null);
    expect(calls.map((c) => c.arguments), [
      {'json': '값'},
      {'json': null},
    ]);
    expect(await device.loadState(), '값');
  });

  test('마감 알림 예약: 날짜를 나눠 보내고, 거절 · 실패는 false', () async {
    final Reminder reminder = (
      id: '1-3',
      title: '제목',
      body: '내용',
      day: DateTime(2027, 1, 2),
      planned: true,
    );
    final calls = _mockPhone((call) => call.method == 'schedule' ? 1 : false);
    final device = DeviceBridge(isIphone: true);
    expect(await device.schedule([reminder]), isTrue);
    expect(calls.single.arguments, {
      'items': [
        {
          'id': '1-3',
          'title': '제목',
          'body': '내용',
          'year': 2027,
          'month': 1,
          'day': 2,
          'hour': 9,
        },
      ],
    });
    expect(await device.requestNotifications(), isFalse);
    // 아이폰이 아니면 예약했다고 하지 않는다
    expect(await DeviceBridge(isIphone: false).schedule([reminder]), isFalse);
  });

  test('채널이 없거나 아이폰 쪽이 실패해도 멈추지 않고 false', () async {
    // 채널이 없으면 휴대폰이 빈 답을 준다
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler(_channel.name, (_) async => null);
    final device = DeviceBridge(isIphone: true);
    expect(await device.openUrl('https://example.com'), isFalse);
    expect(await device.loadState(), isNull);
    _mockPhone((_) => throw PlatformException(code: 'fail'));
    expect(await device.openUrl('https://example.com'), isFalse);
  });

  test('아이폰이 아니면 채널을 부르지 않는다', () {
    expect(DeviceBridge().isIphone, isFalse); // 테스트는 Chrome에서 돈다
  });
}
