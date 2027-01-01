import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../previews.dart';
import 'portrait_gradient.dart';
import 'portrait_photo.dart';

/// The owner's photo in a diamond, with the head sticking out of its top.
class Portrait extends ConsumerWidget {
  const Portrait({super.key, required this.maxSize});

  final double maxSize;

  /// The outline of the diamond and the head, for a portrait that fills
  /// [bounds], as convex polygons.
  static List<List<Offset>> convexOutlineIn(Rect bounds) => [
    for (final part in [bounds.size.diamondCorners, bounds.size.headCorners])
      [for (final corner in part) bounds.topLeft + corner],
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
    width: maxSize,
    child: AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: .expand,
        children: [
          const ClipPath(clipper: _DiamondClipper(), child: PortraitGradient()),
          ClipPath(
            clipper: const _DiamondBottomClipper(),
            child: RawImage(
              image: ref.watch(portraitPhotoProvider).value,
              filterQuality: .medium,
            ),
          ),
        ],
      ),
    ),
  );
}

class _DiamondClipper extends CustomClipper<Path> {
  const _DiamondClipper();

  @override
  Path getClip(Size size) => size.diamond;

  @override
  bool shouldReclip(_DiamondClipper oldClipper) => false;
}

class _DiamondBottomClipper extends CustomClipper<Path> {
  const _DiamondBottomClipper();

  @override
  Path getClip(Size size) =>
      size.diamond..addRect(.fromLTRB(0, 0, size.width, size.diamondCenter.dy));

  @override
  bool shouldReclip(_DiamondBottomClipper oldClipper) => false;
}

extension on Size {
  // Make the diamond smaller than the photo, to hide its top corner behind the
  // head. Without this, the corner sticks out above the hair.
  double get _diamondWidth => 0.9 * width;

  /// Its bottom corner is at the photo's bottom edge.
  Offset get diamondCenter => Offset(width / 2, height - _diamondWidth / 2);

  /// Two for each rounded corner of the [diamond].
  List<Offset> get diamondCorners => [
    for (final (x, y) in const [
      (-0.04, -0.96),
      (0.04, -0.96),
      (0.96, -0.04),
      (0.96, 0.04),
      (0.04, 0.96),
      (-0.04, 0.96),
      (-0.96, 0.04),
      (-0.96, -0.04),
    ])
      diamondCenter + Offset(x, y) * (_diamondWidth / 2),
  ];

  /// Around the part of the photo above the [diamond].
  List<Offset> get headCorners => [
    for (final (x, y) in const [
      (0.40, 0.095),
      (0.58, 0.095),
      (0.675, 0.16),
      (0.735, 0.30),
      (0.74, 0.40),
      (0.26, 0.40),
      (0.265, 0.30),
      (0.33, 0.16),
    ])
      Offset(x * width, y * height),
  ];

  Path get diamond {
    final square = RRect.fromRectAndRadius(
      .fromCircle(center: .zero, radius: _diamondWidth / 2 / math.sqrt2),
      .circular(0.05 * _diamondWidth),
    );
    final toDiamond = Matrix4.translationValues(
      diamondCenter.dx,
      diamondCenter.dy,
      0,
    )..rotateZ(math.pi / 4);
    return (Path()..addRRect(square)).transform(toDiamond.storage);
  }
}

@ReadingPreview('Portrait')
Widget portraitPreview() => const Portrait(maxSize: 360);
