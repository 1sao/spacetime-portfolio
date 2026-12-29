import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

/// Whether the event that the page is handling, `window.event`, is a wheel
/// event from a trackpad in a Chromium browser on Windows. Flutter reports such
/// an event as a mouse's.
///
/// A wheel event has two numbers for each axis: `deltaY` is the distance in
/// pixels, and the older `wheelDeltaY` has the opposite sign. For a trackpad,
/// both are the same distance, such as 30 and -30. For a mouse, `wheelDeltaY`
/// counts notches, 120 for each, so one notch is, for example, 100 and -120.
bool isCurrentEventFromWindowsTrackpad() {
  // Check only on Windows. Without this, a mouse in Chrome on Linux counts as
  // a trackpad, because both numbers are the same distance for it too.
  if (ui_web.BrowserDetection.instance.operatingSystem !=
      ui_web.OperatingSystem.windows) {
    return false;
  }
  // Flutter calls its pointer handlers while the page handles the event.
  final event = web.window.event;
  if (event == null || !event.isA<web.WheelEvent>()) return false;
  final wheel = event as web.WheelEvent;
  return _isOpposite(wheel.deltaX, wheel.wheelDeltaX) &&
      _isOpposite(wheel.deltaY, wheel.wheelDeltaY);
}

// Allow a difference below 1, because `wheelDelta` has no fraction.
bool _isOpposite(double delta, double wheelDelta) =>
    (delta + wheelDelta).abs() < 1;

extension on web.WheelEvent {
  external double get wheelDeltaX;
  external double get wheelDeltaY;
}
