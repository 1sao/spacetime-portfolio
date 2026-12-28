import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../scene/framing/focal_lengths.dart';
import '../../space/camera/camera.dart';
import '../../space/frame_snapshot.dart';
import '../../viewport/window_size.dart';
import '../spacing.dart';
import 'leader.dart';

/// Changes only when the window's size changes.
final titleLayoutProvider = Provider<TitleLayout>(
  (ref) => TitleLayout.of(
    ref.watch(
      windowSizeProvider.select(
        (window) => window.widthClass.landingNavigationOrientation,
      ),
    ),
    focalLength: ref.watch(focalLengthsProvider).stations,
  ),
);

/// Where the Landing's body titles lie.
sealed class TitleLayout {
  const TitleLayout();

  // TODO: Fall back to the column when the titles do not fit in a row, as
  // with a large text scale.
  factory TitleLayout.of(
    LandingNavigationOrientation orientation, {
    required double focalLength,
  }) => switch (orientation) {
    LandingNavigationOrientation.vertical => const _TitleColumn(),
    LandingNavigationOrientation.horizontal => _TitleRow(
      spaceAboveBodies: math.min(
        focalLength * _titleRowSpacePerFocalLength,
        SiteSpacing.titleRow,
      ),
    ),
  };

  /// The bodies' leaders, in page order. Null if the hole or a body is
  /// behind the camera.
  List<Leader>? leadersIn(FrameSnapshot frame) {
    final hole = frame.camera.pixelOf(Vector3.zero(), frame.screen);
    if (hole == null) return null;
    final bodyBoxes = <Rect>[];
    for (final body in frame.bodies) {
      final sphere = body.sphere;
      final center = frame.camera.pixelOf(sphere.center, frame.screen);
      if (center == null) return null;
      bodyBoxes.add(
        Rect.fromCircle(
          center: center,
          radius: frame.camera.projectedRadius(sphere.center, sphere.radius),
        ),
      );
    }
    return _leadersOf(bodyBoxes, hole: hole);
  }

  List<Leader> _leadersOf(List<Rect> bodyBoxes, {required Offset hole});

  /// The row moves closer to the bodies as they get smaller.
  static const _titleRowSpacePerFocalLength = 1 / 25;
}

/// All the titles are in one row, and each leader leans toward the hole.
final class _TitleRow extends TitleLayout {
  const _TitleRow({required this.spaceAboveBodies});

  /// From the highest body up to the leaders' ends, in logical pixels.
  final double spaceAboveBodies;

  @override
  List<Leader> _leadersOf(List<Rect> bodyBoxes, {required Offset hole}) {
    final highest = bodyBoxes.fold(
      double.infinity,
      (highest, box) => math.min(highest, box.top),
    );
    return [
      for (final box in bodyBoxes)
        Leader.upTo(
          highest - spaceAboveBodies,
          bodyBox: box,
          lean: box.center.dx < hole.dx ? LeaderLean.right : LeaderLean.left,
        ),
    ];
  }
}

/// Each title is on the right of its body.
final class _TitleColumn extends TitleLayout {
  const _TitleColumn();

  static const _rise = 24.0;

  @override
  List<Leader> _leadersOf(List<Rect> bodyBoxes, {required Offset hole}) => [
    for (final box in bodyBoxes)
      Leader.risingBy(_rise, bodyBox: box, lean: LeaderLean.right),
  ];
}

extension on Camera {
  Offset? pixelOf(Vector3 point, Screen screen) =>
      switch (project(point, screen)) {
        final pixel? => Offset(pixel.x, pixel.y),
        null => null,
      };
}
