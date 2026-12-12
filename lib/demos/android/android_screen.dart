import 'package:material_ui/material_ui.dart';

import 'android_scroll_behavior.dart';

/// Gives [child] the setting of an app on an Android screen of [size]: the
/// screen's size, Android's look and scrolling, and no safe areas.
class AndroidScreen extends StatelessWidget {
  const AndroidScreen({super.key, required this.size, required this.child});

  final Size size;
  final Widget child;

  static final _theme = ThemeData(platform: .android);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: size,
        padding: .zero,
        viewPadding: .zero,
        viewInsets: .zero,
        // Keep the app's text at its own size. Without this, the visitor's
        // text scale enlarges it in a screen of fixed size.
        textScaler: .noScaling,
      ),
      child: Theme(
        data: _theme,
        child: ScrollConfiguration(
          behavior: const AndroidScrollBehavior(),
          // Hide the route's PrimaryScrollController from the demo. Without
          // this, the Page Down key scrolls the demo, not the page, because on
          // Android Flutter attaches the app's vertical scroll views to it.
          child: PrimaryScrollController.none(child: child),
        ),
      ),
    ),
  );
}
