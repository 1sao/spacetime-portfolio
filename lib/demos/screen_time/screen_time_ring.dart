import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'screen_time_content.dart';
import 'screen_time_theme.dart';

/// The day's screen time limit as a ring, with a segment for each app and one
/// for the time that is left.
class ScreenTimeRing extends StatelessWidget {
  const ScreenTimeRing({
    super.key,
    required this.apps,
    required this.limitInMinutes,
  });

  final List<UsedApp> apps;
  final int limitInMinutes;

  static const _diameter = 292.0;
  static const _thickness = 58.0;
  static const _timeLeftColor = Color(0xFF52669F);

  @override
  Widget build(BuildContext context) {
    final minutesUsed = apps.totalMinutesUsed;
    final minutesLeft = limitInMinutes - minutesUsed;
    return SizedBox.square(
      dimension: _diameter,
      child: Stack(
        fit: .expand,
        children: [
          for (final (index, app) in apps.indexed)
            _RingSegment(
              start: apps.take(index).totalMinutesUsed / limitInMinutes,
              length: app.minutesUsed / limitInMinutes,
              color: app.color,
              child: _MinutesUsed(app),
            ),
          _RingSegment(
            start: minutesUsed / limitInMinutes,
            length: minutesLeft / limitInMinutes,
            color: _timeLeftColor,
          ),
          Center(child: _MinutesLeft(minutesLeft)),
        ],
      ),
    );
  }
}

extension on Iterable<UsedApp> {
  int get totalMinutesUsed => fold(0, (total, app) => total + app.minutesUsed);
}

/// A part of the ring, with [child] on its middle. [start] and [length] are
/// fractions of the full ring, clockwise from the top.
class _RingSegment extends StatelessWidget {
  const _RingSegment({
    required this.start,
    required this.length,
    required this.color,
    this.child,
  });

  final double start;
  final double length;
  final Color color;
  final Widget? child;

  static const _middleRadius =
      (ScreenTimeRing._diameter - ScreenTimeRing._thickness) / 2;

  @override
  Widget build(BuildContext context) {
    final startAngle = 2 * pi * start - pi / 2;
    final sweepAngle = 2 * pi * length;
    return CustomPaint(
      painter: _RingSegmentPainter(
        startAngle: startAngle,
        sweepAngle: sweepAngle,
        color: color,
      ),
      child: Transform.translate(
        offset: .fromDirection(startAngle + sweepAngle / 2, _middleRadius),
        child: Center(child: child),
      ),
    );
  }
}

class _RingSegmentPainter extends CustomPainter {
  const _RingSegmentPainter({
    required this.startAngle,
    required this.sweepAngle,
    required this.color,
  });

  final double startAngle;
  final double sweepAngle;
  final Color color;

  static const _gapAngle = 0.024;
  static const _cornerRadius = 11.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw a smaller shape, and grow it to full size with a round-jointed
    // stroke. This rounds the corners, which Path has no simple way to do.
    final outerRadius = size.width / 2 - _cornerRadius;
    final innerRadius =
        size.width / 2 - ScreenTimeRing._thickness + _cornerRadius;
    final outerInset = _gapAngle / 2 + _cornerRadius / outerRadius;
    final innerInset = _gapAngle / 2 + _cornerRadius / innerRadius;
    assert(
      sweepAngle >= 2 * innerInset,
      'The segment is too short for its corners.',
    );
    final center = size.center(.zero);
    final shape = Path()
      ..arcTo(
        .fromCircle(center: center, radius: outerRadius),
        startAngle + outerInset,
        sweepAngle - 2 * outerInset,
        true,
      )
      ..arcTo(
        .fromCircle(center: center, radius: innerRadius),
        startAngle + sweepAngle - innerInset,
        2 * innerInset - sweepAngle,
        false,
      )
      ..close();
    final paint = Paint()..color = color;
    canvas
      ..drawPath(shape, paint)
      ..drawPath(
        shape,
        paint
          ..style = .stroke
          ..strokeWidth = 2 * _cornerRadius
          ..strokeJoin = .round,
      );
  }

  @override
  bool shouldRepaint(_RingSegmentPainter oldDelegate) =>
      startAngle != oldDelegate.startAngle ||
      sweepAngle != oldDelegate.sweepAngle ||
      color != oldDelegate.color;
}

class _MinutesUsed extends StatelessWidget {
  const _MinutesUsed(this.app);

  final UsedApp app;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    children: [
      Icon(app.icon, size: 26, color: ScreenTimeTheme.darkInk),
      Text(
        '${app.minutesUsed}',
        style: const TextStyle(
          color: ScreenTimeTheme.darkInk,
          fontSize: 18,
          height: 1,
          fontWeight: .w800,
        ),
      ),
    ],
  );
}

class _MinutesLeft extends StatelessWidget {
  const _MinutesLeft(this.minutes);

  final int minutes;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    children: [
      Text(
        '$minutes',
        style: const TextStyle(
          fontSize: 88,
          height: 0.84,
          fontWeight: .w800,
          letterSpacing: -3.2,
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        ScreenTimeContent.minutesLeftLabel,
        style: TextStyle(fontSize: 16, fontWeight: .w600),
      ),
    ],
  );
}
