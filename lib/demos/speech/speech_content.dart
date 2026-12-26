/// The words and the voice's waveform that the speech demo shows.
abstract final class SpeechContent {
  static const note = "Artist's rendition";
  static const semanticLabel =
      'A phone with an app that speaks for people with speech impairments';

  static const title = 'Speak';
  static const phrase = [
    SpokenWord('A ', barHeights: [4, 4, 21, 21]),
    SpokenWord(
      'window\n',
      barHeights: [4, 4, 4, 27, 11, 10, 46, 48, 42, 40, 41, 23, 4, 18, 30, 12],
    ),
    SpokenWord(
      'seat,\n',
      barHeights: [4, 4, 4, 4, 4, 4, 4, 13, 24, 4, 11, 37, 53, 58, 31, 15],
    ),
    SpokenWord(
      'please',
      barHeights: [4, 4, 4, 4, 23, 22, 4, 33, 56, 71, 70, 50, 37, 37, 4, 4],
    ),
  ];
  static const speakingAloud = 'Speaking aloud';
  static const saidAloud = 'Said aloud';
  static const listening = 'Listening…';
  static const tapToTalk = 'Tap to talk';

  static const speakTab = 'Speak';
  static const smartHomeTab = 'Smart home';
  static const trainTab = 'Train';
}

class SpokenWord {
  const SpokenWord(this.text, {required this.barHeights});

  final String text;

  /// The voice's waveform from the end of the previous word to the end of this
  /// one.
  final List<double> barHeights;
}

extension SpokenWords on Iterable<SpokenWord> {
  List<double> get barHeights => [for (final word in this) ...word.barHeights];
}
