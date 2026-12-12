// TODO: Use coerceAtLeast and coerceAtMost in place of math.max and
// math.min across the project.

/// Kotlin's `coerceAtLeast` and `coerceAtMost`. For both ends, use
/// [num.clamp].
extension Coerce<T extends num> on T {
  /// This number, or [minimum] if this number is less.
  T coerceAtLeast(T minimum) => this < minimum ? minimum : this;

  /// This number, or [maximum] if this number is greater.
  T coerceAtMost(T maximum) => this > maximum ? maximum : this;
}
