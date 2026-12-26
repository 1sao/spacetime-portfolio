import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../keyboard_focus_painter.dart';
import '../previews.dart';
import '../type.dart';
import 'site_link.dart';

class TextLink extends StatelessWidget {
  const TextLink(this.text, {super.key, required this.uri});

  final String text;
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    final style = context.type.body.copyWith(
      color: SiteColors.signalAmber,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: SiteColors.signalAmber,
    );
    return SiteLink(
      uri: uri,
      builder: (context, highlight) => CustomPaint(
        foregroundPainter: highlight == .focused
            ? const KeyboardFocusPainter(borderRadius: .all(.circular(3)))
            : null,
        // Defer to SiteLink's hand cursor. Without this, the Text shows the
        // text cursor, as every Text in a selection area does.
        child: DefaultSelectionStyle.merge(
          mouseCursor: .defer,
          child: Text(text, style: style),
        ),
      ),
    );
  }
}

@ReadingPreview('TextLink')
Widget textLinkPreview() =>
    TextLink('[All licenses]', uri: Uri.parse('https://example.com'));
