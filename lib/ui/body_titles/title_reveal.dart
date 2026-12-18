import 'package:flutter/animation.dart';

import 'title_reveal_style.dart';

/// How one leader and its title appear: first the leader draws, then the
/// title. Each starts a little after the one before it in the page.
class TitleReveal {
  /// [controller] runs for the [durationOf] [count] titles in [style].
  factory TitleReveal.of(
    Animation<double> controller, {
    required int index,
    required int count,
    required TitleRevealStyle style,
  }) {
    final totalSeconds = _secondsOf(count, style);
    final startSeconds = index * _staggerSeconds;
    final titleSeconds = _leaderSeconds + style.lettersSeconds;
    final progress = CurvedAnimation(
      parent: controller,
      curve: Interval(
        startSeconds / totalSeconds,
        (startSeconds + titleSeconds) / totalSeconds,
        curve: Curves.easeOut,
      ),
    );
    final leaderEnd = _leaderSeconds / titleSeconds;
    final title = CurvedAnimation(
      parent: progress,
      curve: Interval(leaderEnd, 1),
    );
    final squares = style.squares;
    return TitleReveal._(
      style: style,
      leader: CurvedAnimation(parent: progress, curve: Interval(0, leaderEnd)),
      title: title,
      underline: squares == null
          ? title
          : CurvedAnimation(
              parent: title,
              curve: _FunctionCurve(squares.lineFractionAt),
            ),
      descriptor: squares == null
          ? title
          : CurvedAnimation(
              parent: title,
              // Fade in a few steps, as the pixel art's colors do.
              curve: const Interval(0.5, 1, curve: _Steps(4)),
            ),
    );
  }

  TitleReveal._({
    required this.style,
    required this.leader,
    required this.title,
    required this.underline,
    required this.descriptor,
  });

  final TitleRevealStyle style;

  /// From 0 to 1.
  final Animation<double> leader;

  /// How far the title's letters are shown, from 0 to 1.
  final Animation<double> title;

  /// How much of the line under the title shows, from 0 to 1.
  final Animation<double> underline;

  /// The descriptor's opacity, from 0 to 1.
  final Animation<double> descriptor;

  static Duration durationOf(int count, TitleRevealStyle style) =>
      Duration(milliseconds: (1000 * _secondsOf(count, style)).round());

  static double _secondsOf(int count, TitleRevealStyle style) =>
      _leaderSeconds + style.lettersSeconds + (count - 1) * _staggerSeconds;

  static const _leaderSeconds = 0.275;
  static const _staggerSeconds = 0.1;
}

/// Jumps from 0 to 1 in [count] equal steps.
class _Steps extends Curve {
  const _Steps(this.count);

  final int count;

  @override
  double transformInternal(double t) => (t * count).floor() / count;
}

/// Gives what [function] gives, which must be 0 at 0 and 1 at 1.
class _FunctionCurve extends Curve {
  const _FunctionCurve(this.function);

  final double Function(double t) function;

  @override
  double transformInternal(double t) => function(t);
}
