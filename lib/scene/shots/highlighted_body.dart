import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/system/body.dart';

/// The body that the visitor points at or focuses, itself or by its title,
/// while the app is resumed.
// TODO: Introduce ids for the bodies and the hole, so that the hole can be
// highlighted too.
final highlightedBodyProvider = Provider<ValueNotifier<Body?>>((ref) {
  final body = ValueNotifier<Body?>(null);
  ref.onDispose(body.dispose);
  return body;
});
