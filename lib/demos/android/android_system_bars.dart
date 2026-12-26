import 'package:material_ui/material_ui.dart';

import 'android_clock.dart';
import 'android_gesture_bar.dart';

/// Android's status bar and gesture bar over [child], edge to edge, in the
/// theme's ink.
///
/// [child] fills the whole screen and paints its own background under the
/// bars. It gets the bars' heights as `MediaQuery` padding.
class AndroidSystemBars extends StatelessWidget {
  const AndroidSystemBars({
    super.key,
    this.isInAirplaneMode = false,
    required this.child,
  });

  final bool isInAirplaneMode;
  final Widget child;

  static const _statusBarHeight = 36.0;
  static const _gestureBarHeight = 20.0;
  static const _barsPadding = EdgeInsets.only(
    top: _statusBarHeight,
    bottom: _gestureBarHeight,
  );

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Stack(
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(padding: _barsPadding, viewPadding: _barsPadding),
            child: child,
          ),
        ),
        Positioned(
          top: 0,
          left: 22,
          right: 22,
          height: _statusBarHeight,
          child: _StatusBar(isInAirplaneMode: isInAirplaneMode, ink: ink),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _gestureBarHeight,
          child: Center(
            child: AndroidGestureBar(size: const Size(108, 4), ink: ink),
          ),
        ),
      ],
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.isInAirplaneMode, required this.ink});

  final bool isInAirplaneMode;
  final Color ink;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 4,
    children: [
      AndroidClock(
        style: TextStyle(
          color: ink,
          fontSize: 13,
          fontWeight: .w500,
          letterSpacing: 0.2,
        ),
      ),
      const Spacer(),
      for (final icon in [
        if (isInAirplaneMode)
          Icons.airplanemode_active
        else ...[
          Icons.wifi,
          Icons.signal_cellular_alt,
        ],
        Icons.battery_5_bar,
      ])
        Icon(icon, size: 15, color: ink),
    ],
  );
}
