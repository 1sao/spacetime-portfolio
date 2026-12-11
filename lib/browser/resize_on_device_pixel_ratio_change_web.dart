import 'package:web/web.dart' as web;

import 'detect_web_kit_web.dart';

// Send `resize` in WebKit when the device pixel ratio changes. Without this,
// the page shrinks or grows after Safari moves to another screen: Safari
// sends no `resize` then, and Flutter measures the window only on `resize`.
void resizeOnDevicePixelRatioChange() {
  if (detectWebKit()) _resizeOnNextChange();
}

// Watch the new ratio after each change. Without this, only the first change
// sends `resize`: a query matches one ratio.
void _resizeOnNextChange() {
  final query = web.window.matchMedia(
    '(resolution: ${web.window.devicePixelRatio}dppx)',
  );
  web.EventStreamProviders.changeEvent.forTarget(query).first.then((_) {
    web.window.visualViewport?.dispatchEvent(web.Event('resize'));
    _resizeOnNextChange();
  });
}
