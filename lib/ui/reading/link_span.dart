import 'package:material_ui/material_ui.dart';

import '../type.dart';
import 'text_link.dart';

/// A [TextLink] inside a paragraph. Keep its text to a few words, because it
/// moves whole to the next line, and breaks only if it is wider than a line. A
/// [TextSpan] with a recognizer can break anywhere, but the keyboard cannot
/// focus it.
class LinkSpan extends WidgetSpan {
  /// Pass a comma or a period after the link as [punctuation], not at the start
  /// of the next [TextSpan]. Otherwise a line can start with that comma or
  /// period, while the link stays at the end of the line above.
  LinkSpan(String text, {required Uri uri, String punctuation = ''})
    : super(
        alignment: .baseline,
        baseline: .alphabetic,
        // Leave the text scaling to the paragraph, which scales the widgets
        // in it. Without this, the link's text is scaled twice.
        child: MediaQuery.withNoTextScaling(
          child: Builder(
            builder: (context) => Row(
              mainAxisSize: .min,
              crossAxisAlignment: .baseline,
              textBaseline: .alphabetic,
              children: [
                Flexible(child: TextLink(text, uri: uri)),
                if (punctuation.isNotEmpty)
                  Text(punctuation, style: context.type.body),
              ],
            ),
          ),
        ),
      );
}
