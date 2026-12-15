import 'package:riverpod/riverpod.dart';

import '../../space/system/body.dart';
import '../../space/system/system.dart';
import 'pixel_art.dart';

final isCloseUpProvider = Provider<bool>(
  (ref) => ref.watch(
    pixelArtProvider.select(
      (pixelArt) => pixelArt?.effects.contains(PixelArtEffect.closeUp) ?? false,
    ),
  ),
);

/// How much larger the Landing shows the system. 1 without pixel art.
final landingZoomProvider = Provider<double>(
  (ref) => ref.watch(
    pixelArtProvider.select((pixelArt) => pixelArt?.landingZoom ?? 1),
  ),
);

/// The bodies of the system, each with its camera nearer.
final closeUpBodies = {
  for (final MapEntry(key: section, value: body) in bodies.entries)
    section: Body(
      orbit: body.orbit,
      radius: body.radius,
      spinRate: body.spinRate,
      obliquity: body.obliquity,
      look: body.look,
      cameraDistanceInRadii: body.cameraDistanceInRadii * 0.72,
    ),
};
