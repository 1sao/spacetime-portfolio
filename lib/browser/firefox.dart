import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'detect_firefox.dart'
    if (dart.library.js_interop) 'detect_firefox_web.dart';

final isFirefoxProvider = Provider<bool>((ref) => detectFirefox());
