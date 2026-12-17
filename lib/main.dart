import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'browser/resize_on_device_pixel_ratio_change.dart'
    if (dart.library.js_interop) 'browser/resize_on_device_pixel_ratio_change_web.dart';
import 'telemetry/crash_reports.dart'
    if (dart.library.js_interop) 'telemetry/crash_reports_web.dart';
import 'third_party_licenses.dart';

Future<void> main() async {
  setUrlStrategy(_CollapsingPathUrlStrategy());
  addThirdPartyLicenses();
  resizeOnDevicePixelRatioChange();
  // TODO: Test WebAddressBar.enable() on the live site over HTTPS. Over
  //  plain HTTP, Chrome on Android throttles the touch moves that it
  //  rebuilds, so the page scrolls in jumps and loses flings. Also, the
  //  area under the address bar stays black while a finger is down.
  await runWithCrashReports(() => runApp(const ProviderScope(child: App())));
}

/// The browser reads `//work` as the host `work`, and the app fails to start
/// when Flutter writes that path back to the history.
class _CollapsingPathUrlStrategy extends PathUrlStrategy {
  _CollapsingPathUrlStrategy()
    : super(BrowserPlatformLocation(), /* includeHash: */ true);

  @override
  String getPath() => super.getPath().replaceFirst(RegExp('^/+'), '/');
}
