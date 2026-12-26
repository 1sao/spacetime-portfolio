import 'package:material_ui/material_ui.dart';

import 'app_tile.dart';
import 'launcher_content.dart';

/// The tile of an app that comes back from a backup. It is dark until
/// [hasAnimationStarted] is true, then it fills with the app's colors. A tile
/// with a higher [order] fills later. With reduced motion, the tile is never
/// dark.
class RestoredAppTile extends StatelessWidget {
  const RestoredAppTile(
    this.app, {
    super.key,
    required this.order,
    required this.hasAnimationStarted,
  });

  final LauncherApp app;
  final int order;
  final bool hasAnimationStarted;

  static const _fillTime = Durations.extralong4;
  static const _timeBetweenStarts = Durations.medium2;

  @override
  Widget build(BuildContext context) {
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final delay = _timeBetweenStarts * order;
    final duration = delay + _fillTime;
    return TweenAnimationBuilder(
      tween: Tween<double>(
        begin: 0,
        end: hasAnimationStarted || isMotionReduced ? 1 : 0,
      ),
      duration: isMotionReduced ? .zero : duration,
      curve: Interval(
        delay.inMilliseconds / duration.inMilliseconds,
        1,
        curve: Curves.easeInOut,
      ),
      builder: (_, fill, _) => AppTile(app, fill: fill),
    );
  }
}
