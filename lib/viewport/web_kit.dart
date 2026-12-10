import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'detect_web_kit.dart'
    if (dart.library.js_interop) 'detect_web_kit_web.dart';

/// Whether WebKit draws the page: Safari, and every browser on iOS.
final isWebKitProvider = Provider<bool>((ref) => detectWebKit());
