import 'pixel_art.dart';

/// How the sky's clouds look with [PixelArtEffect.stars].
enum SkyStyle {
  /// As a pixel artist draws a night sky. Most of it has the darkest tone, and
  /// the clouds gather in a band across the Landing. One ramp goes from navy to
  /// plum by how light a cloud is, and the light comes from one side. The tones
  /// have hard edges.
  drawn(details: 1.3, seamWidth: 0.2, coveringLight: null),

  /// As [drawn], with clouds of round puffs in a muted mauve, lit from the
  /// upper left of the Landing. The hole is drawn over the sky, as an object
  /// in front of it.
  puffs(details: 0.5, seamWidth: 0.2, coveringLight: 0.22);

  const SkyStyle({
    required this.details,
    required this.seamWidth,
    required this.coveringLight,
  });

  /// How strong the fine detail of the clouds is.
  final double details;

  /// The part of a step from one tone to the next where the two blend, from 0
  /// to 1.
  final double seamWidth;

  /// The hole's light, from 0 to 1 in its brightest channel, from which it
  /// covers the sky with its own colors. Fainter light leaves the sky as it is.
  /// Null adds all of the hole's light to the sky.
  final double? coveringLight;
}
