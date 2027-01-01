import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../portrait.dart';
import 'logo_pile.dart';
import 'logo_pile_view.dart';
import 'speech/logo_opinions.dart';
import 'speech/logo_speech.dart';
import 'speech/speech_box.dart';

/// A [LogoPileView] and the owner's portrait, which says something about the
/// logo that the visitor drags.
class LogoPileWithSpeech extends HookWidget {
  const LogoPileWithSpeech({
    super.key,
    required this.size,
    required this.floorGapWidth,
    required this.portrait,
    required this.textKey,
  });

  final Size size;
  final double floorGapWidth;

  /// Where the portrait lies, from the top left corner of this widget.
  final Rect portrait;

  /// The key of the widget with the section's text, which the logos bounce off.
  final GlobalKey textKey;

  @override
  Widget build(BuildContext context) {
    final pile = useMemoized(
      () => LogoPile(logoHeight: LogoPileView.logoHeight),
    );
    final speech = useMemoized(() => LogoSpeech(pile));
    useEffect(
      () => () {
        speech.dispose();
        pile.dispose();
      },
      const [],
    );
    useListenable(speech);
    final topic = speech.topic;

    final diamond = Portrait.diamondIn(portrait);
    useEffect(() {
      speech.speechBoxSpace = SpeechBox.spaceBeside(diamond);
      return null;
    }, [diamond]);

    return Stack(
      clipBehavior: .none,
      children: [
        LogoPileView(
          pile: pile,
          size: size,
          floorGapWidth: floorGapWidth,
          portrait: portrait,
          textKey: textKey,
        ),
        SpeechBox(
          diamond: diamond,
          text: topic?.opinion,
          onShapeChange: (box) => pile.speechBox = box,
          onTyped: () => speech.finish(topic),
        ),
        Positioned.fromRect(
          rect: portrait,
          // Without this, the photo takes the pointer from the logos beside the
          // head, also where it is transparent.
          child: IgnorePointer(
            child: Portrait(
              maxSize: portrait.width,
              areEyesLit: speech.isExcited,
            ),
          ),
        ),
      ],
    );
  }
}
