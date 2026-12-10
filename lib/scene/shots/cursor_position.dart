import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart';

/// Where the mouse cursor is on the window, as a fraction of the window's
/// size: (0, 0) at the top left, (1, 1) at the bottom right. Null while no
/// cursor is on the window. It changes at each mouse move, so it is a
/// notifier rather than Riverpod state.
final cursorPositionProvider = Provider<ValueNotifier<Vector2?>>((ref) {
  final position = ValueNotifier<Vector2?>(null);
  ref.onDispose(position.dispose);
  return position;
});
