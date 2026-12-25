import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/link.dart';

import '../../telemetry/analytics.dart';
import '../../telemetry/analytics_event.dart';

/// A link that is reported to analytics. On the web, [Link] is an `<a href>`,
/// so the browser can open the link in a new tab or copy its address.
class SiteLink extends HookConsumerWidget {
  const SiteLink({super.key, required this.uri, required this.builder});

  final Uri uri;
  final Widget Function(BuildContext context, LinkHighlight highlight) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isHovered = useState(false);
    final hasKeyboardFocus = useState(false);
    final highlight = switch ((hasKeyboardFocus.value, isHovered.value)) {
      (true, _) => LinkHighlight.focused,
      (false, true) => LinkHighlight.hovered,
      (false, false) => LinkHighlight.none,
    };
    return Link(
      uri: uri,
      target: uri.target,
      builder: (context, followLinkUnreported) {
        Future<void> followLink() async {
          final opening = followLinkUnreported!();
          ref.read(analyticsProvider).report(LinkOpened(uri));
          await opening;
        }

        return FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (isShown) => isHovered.value = isShown,
          onShowFocusHighlight: (isShown) => hasKeyboardFocus.value = isShown,
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => followLink(),
            ),
            // On the web, Enter gives this intent.
            ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
              onInvoke: (_) => followLink(),
            ),
          },
          child: GestureDetector(
            onTap: followLink,
            child: builder(context, highlight),
          ),
        );
      },
    );
  }
}

enum LinkHighlight { none, hovered, focused }

extension on Uri {
  /// Opens a full web address in a new tab. A page of the site, such as
  /// `/privacy`, and a `mailto:` address have no authority.
  LinkTarget get target => hasAuthority ? .blank : .self;
}
