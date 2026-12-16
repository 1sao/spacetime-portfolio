import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/link.dart';

import '../../telemetry/analytics.dart';
import '../../telemetry/analytics_event.dart';
import '../colors.dart';
import '../keyboard_focus_painter.dart';
import '../previews.dart';
import '../type.dart';

/// On the web, [Link] is an `<a href>`, so the browser can open the link in
/// a new tab or copy its address.
class TextLink extends HookConsumerWidget {
  const TextLink(this.text, {super.key, this.uri});

  final String text;
  final Uri? uri;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasKeyboardFocus = useState(false);
    final style = context.type.body.copyWith(
      color: SiteColors.signalAmber,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: SiteColors.signalAmber,
    );
    return Link(
      uri: uri,
      builder: (context, followLinkUnreported) {
        final uri = this.uri;
        final followLink = followLinkUnreported == null || uri == null
            ? null
            : () async {
                final opening = followLinkUnreported();
                ref.read(analyticsProvider).report(LinkOpened(uri));
                await opening;
              };
        return FocusableActionDetector(
          enabled: followLink != null,
          mouseCursor: followLink == null
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          onShowFocusHighlight: (isShown) => hasKeyboardFocus.value = isShown,
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => followLink?.call(),
            ),
          },
          child: GestureDetector(
            onTap: followLink,
            child: CustomPaint(
              foregroundPainter: hasKeyboardFocus.value
                  ? const KeyboardFocusPainter(
                      borderRadius: BorderRadius.all(Radius.circular(3)),
                    )
                  : null,
              // Over a working link, defer to the detector's hand cursor.
              // Without this, the Text shows the text cursor, as every Text
              // in a selection area does.
              child: DefaultSelectionStyle.merge(
                mouseCursor: followLink == null ? null : MouseCursor.defer,
                child: Text(text, style: style),
              ),
            ),
          ),
        );
      },
    );
  }
}

@ReadingPreview('TextLink')
Widget textLinkPreview() =>
    TextLink('[Download the CV, PDF]', uri: Uri.parse('https://example.com'));
