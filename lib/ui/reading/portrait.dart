import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../previews.dart';
import 'portrait_gradient.dart';

/// The owner's photo in a diamond, with the head sticking out of its top.
class Portrait extends StatelessWidget {
  const Portrait({super.key, required this.maxSize});

  final double maxSize;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: maxSize,
    child: AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: .expand,
        children: [
          const ClipPath(clipper: _DiamondClipper(), child: PortraitGradient()),
          ClipPath(
            clipper: const _DiamondBottomClipper(),
            child: Image.asset(
              'images/portrait.webp',
              filterQuality: .medium,
              excludeFromSemantics: true,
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
