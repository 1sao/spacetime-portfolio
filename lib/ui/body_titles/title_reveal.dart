import 'package:flutter/animation.dart';

/// How one leader and its title appear: first the leader draws, then the
/// title. Each starts a little after the one before it in the page.
class TitleReveal {
  /// [controller] runs for the [durationOf] [count] titles.
  factory TitleReveal.of(
    Animation<double> controller, {
    required int index,
    required int count,
  }) {
    final totalSeconds = _secondsOf(count);
    final startSeconds = index * _staggerSeconds;
    final progress = CurvedAnimation(
      parent: controller,
      curve: Interval(
        startSeconds / totalSeconds,
        (startSeconds + _titleSeconds) / totalSeconds,
        curve: Curves.easeOut,
      ),
    );
    return TitleReveal._(
      leader: CurvedAnimation(
        parent: progress,
        curve: const Interval(0, _leaderEnd),
      ),
      title: CurvedAnimation(
        parent: progress,
        curve: const Interval(_leaderEnd, 1),
      ),
    );
  }

  TitleReveal._({required this.leader, required this.title});

  /// From 0 to 1.
  final Animation<double> leader;

  /// From 0 to 1.
  final Animation<double> title;

  static Duration durationOf(int count) =>
      Duration(milliseconds: (1000 * _secondsOf(count)).round());

  static double _secondsOf(int count) =>
      _titleSeconds + (count - 1) * _staggerSeconds;

  static const _titleSeconds = 0.5;
  static const _staggerSeconds = 0.1;
  static const _leaderEnd = 0.55;
}
