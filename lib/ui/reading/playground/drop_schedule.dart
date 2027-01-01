import 'tech_logos.dart';

/// Decides when each logo drops: one [LogoWave] after the other.
class DropSchedule {
  static const _secondsBetweenDrops = 0.35;
  static const _secondsBetweenWaves = 3.0;

  var _secondsToNextDrop = 0.0;

  /// The first of the [waiting] logos if it is to drop in this frame, or null.
  TechLogo? next(double seconds, {required List<TechLogo> waiting}) {
    _secondsToNextDrop -= seconds;
    if (_secondsToNextDrop > 0 || waiting.isEmpty) return null;
    final logo = waiting.first;
    final isLastOfWave = waiting.elementAtOrNull(1)?.wave != logo.wave;
    _secondsToNextDrop = isLastOfWave
        ? _secondsBetweenWaves
        : _secondsBetweenDrops;
    return logo;
  }
}
