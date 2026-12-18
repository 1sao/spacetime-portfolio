import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../scene/pixel_art/square_reveal.dart';

final titleRevealStyleProvider =
    NotifierProvider<TitleRevealStyleNotifier, TitleRevealStyle>(
      TitleRevealStyleNotifier.new,
    );

/// The way the body titles appear. The debug panel sets it, and
/// `--dart-define=TITLE_REVEAL=<name>` sets where it starts.
class TitleRevealStyleNotifier extends Notifier<TitleRevealStyle> {
  @override
  TitleRevealStyle build() =>
      TitleRevealStyle.values.asNameMap()[const String.fromEnvironment(
        'TITLE_REVEAL',
      )] ??
      TitleRevealStyle.dither;

  set style(TitleRevealStyle style) => state = style;
}

/// How a body title's letters, underline and descriptor appear once its
/// leader is drawn.
enum TitleRevealStyle {
  /// A smooth wipe from the leader's end, and a smooth fade.
  wipe(lettersSeconds: 0.225, squares: null),

  /// The letters' squares in an ordered dither.
  dither(lettersSeconds: 0.45, squares: .dither),

  /// One letter at a time, row by row.
  typewriter(lettersSeconds: 0.7, squares: .typewriter),

  /// Large blocks that get sharp.
  mosaic(lettersSeconds: 0.5, squares: .mosaic),

  /// A bright beam that leaves the letters behind it.
  scan(lettersSeconds: 0.5, squares: .scan);

  const TitleRevealStyle({required this.lettersSeconds, required this.squares});

  /// How long the letters take to appear, after the leader.
  final double lettersSeconds;

  /// How the letters' squares appear, or null for a smooth wipe.
  final SquareReveal? squares;
}
