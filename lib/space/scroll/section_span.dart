import 'package:flutter/foundation.dart';

/// The scroll offsets at which a section's top and bottom reach the top of
/// the view.
@immutable
class SectionSpan {
  const SectionSpan({required this.top, required this.bottom});

  final double top;
  final double bottom;

  @override
  bool operator ==(Object other) =>
      other is SectionSpan && other.top == top && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(top, bottom);
}
