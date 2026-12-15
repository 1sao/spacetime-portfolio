import 'pixel_art.dart';

/// How the sky's clouds and stars look with [PixelArtEffect.stars].
enum SkyStyle {
  /// The clouds have the fine detail of Star Nest's, and each tone blends into
  /// the next.
  nest(
    details: 1.1,
    seamWidth: null,
    hasDitheredClouds: true,
    stars: .colored,
    coveringLight: null,
  ),

  /// The clouds have flat tones with hard edges between them, and less fine
  /// detail, as drawn clouds do.
  terraced(
    details: 0.5,
    seamWidth: 0.15,
    hasDitheredClouds: false,
    stars: .colored,
    coveringLight: null,
  ),

  /// As [terraced], with half the small stars, and all of them a pale blue.
  calm(
    details: 0.5,
    seamWidth: 0.15,
    hasDitheredClouds: false,
    stars: .calm,
    coveringLight: null,
  ),

  /// As a pixel artist draws a night sky. Most of it has the darkest tone, and
  /// the clouds gather in a band across the Landing. One ramp goes from navy to
  /// plum by how light a cloud is, and the light comes from one side. The tones
  /// have hard edges, and the stars are those of [calm].
  drawn(
    details: 1.3,
    seamWidth: 0.2,
    hasDitheredClouds: false,
    stars: .calm,
    coveringLight: null,
  ),

  /// As [drawn], with clouds of round puffs in a muted mauve, lit from the
  /// upper left of the Landing, and pink stars that sparkle. The hole is drawn
  /// over the sky, as an object in front of it.
  puffs(
    details: 0.5,
    seamWidth: 0.2,
    hasDitheredClouds: false,
    stars: .sparkling,
    coveringLight: 0.22,
  );

  const SkyStyle({
    required this.details,
    required this.seamWidth,
    required this.hasDitheredClouds,
    required this.stars,
    required this.coveringLight,
  });

  /// How strong the fine detail of the clouds is.
  final double details;

  /// The part of a step from one tone to the next where the two blend, from 0
  /// to 1. Null blends them over the whole step.
  final double? seamWidth;

  /// Whether the clouds' tones, and the hole's light over them, join with a
  /// dither. Without it, they have hard edges.
  final bool hasDitheredClouds;

  final StarStyle stars;

  /// The hole's light, from 0 to 1 in its brightest channel, from which it
  /// covers the sky with its own colors. Fainter light leaves the sky as it is.
  /// Null adds all of the hole's light to the sky.
  final double? coveringLight;
}

/// How the small squares of the sky's stars look.
enum StarStyle {
  /// Each star has the color of its Star Nest point: red, orange, white or
  /// blue.
  colored,

  /// As [colored], with half the small stars, and all of them a pale blue.
  calm,

  /// Pink and white, with long arms on the large stars, and half the small
  /// stars.
  sparkling,
}
