// 웹에서 새 탭 열기 — 새 패키지 없이 dart:js_interop으로 window.open을 부른다.
import 'dart:js_interop';

@JS('window.open')
external _Window? _open(String url, String target);

extension type _Window(JSObject _) implements JSObject {
  external set opener(JSAny? value);
}

/// 새 탭으로 연다. 브라우저가 막았으면 false.
/// 'noopener' 옵션을 주면 열렸을 때도 null이 와서 막혔는지 알 수 없다.
/// 그래서 연 다음 opener를 지워 같은 효과(새 탭이 이 앱을 건드리지 못함)를 낸다
bool openInNewTab(String url) {
  final opened = _open(url, '_blank');
  opened?.opener = null;
  return opened != null;
}
