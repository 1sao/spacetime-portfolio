import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/camera/camera.dart';
import '../../viewport/window_size.dart';
import 'scene_screen.dart';

final focalLengthsProvider = Provider<FocalLengths>(
  (ref) => FocalLengths.of(ref.watch(sceneScreenProvider)),
);

/// The focal lengths of the scene's framings on a screen.
class FocalLengths {
  factory FocalLengths.of(Screen screen) {
    final isVertical =
        WidthClass.of(screen.width).landingNavigationOrientation ==
        LandingNavigationOrientation.vertical;
    final lineFractionOfWidth = isVertical ? 0.8 : 0.84;
    final sections = math.min(
      screen.width * lineFractionOfWidth / _lineLengthPerFocalLength,
      screen.height * 1.9,
    );
    return FocalLengths._(
      landing: isVertical
          ? math.min(screen.height * 0.63, screen.width * 1.8)
          : sections,
      sections: sections,
      sky: screen.skyFocalLength,
    );
  }

  const FocalLengths._({
    required this.landing,
    required this.sections,
    required this.sky,
  });

  final double landing;
  final double sections;

  /// The focal length that the stars are placed for. It depends only on the
  /// window's size class, so the stars stay the same between framings, and
  /// when the window's size changes within the class.
  final double sky;
}

extension on Screen {
  /// Near the shortest focal length that the size class's windows usually
  /// have. With a longer one, the stars would crowd in the smaller windows,
  /// and the large stars would be cut.
  double get skyFocalLength => switch (WidthClass.of(width)) {
    // The height alone sets the Landing's focal length here, so it is far
    // shorter on a small phone on its side.
    .compact || .medium when height < _compactHeightEnd => 230,
    .compact => 360,
    .medium => 560,
    .expanded => 880,
    .large => 1260,
  };
}

/// Where Material 3's compact window height class ends.
const _compactHeightEnd = 480;

const _lineLengthPerFocalLength = 0.8;
