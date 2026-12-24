import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../../ui/type.dart';
import '../android/android_clock.dart';
import '../android/android_gesture_bar.dart';
import '../android/current_minute.dart';
import 'app_tile.dart';
import 'launcher_content.dart';
import 'restored_app_tile.dart';

/// The home screen of the tablets in a truck fleet.
class LauncherScreen extends StatelessWidget {
  const LauncherScreen({super.key, required this.hasBeenSeen});

  final bool hasBeenSeen;

  static const _wallpaperPlaceholderColor = Color(0xFF6F3D1E);

  @override
  Widget build(BuildContext context) => Material(
    color: _wallpaperPlaceholderColor,
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Colors.white, height: 1.25),
      child: Stack(
        fit: .expand,
        children: [
          Image.asset('images/valles-marineris.webp', fit: .cover),
          Padding(
            padding: const .fromLTRB(76, 74, 64, 72),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                const Expanded(child: _ClockAndUnit()),
                _AppGrid(hasBeenSeen: hasBeenSeen),
              ],
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 14,
            child: Center(
              child: AndroidGestureBar(size: Size(220, 6), ink: Colors.white),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ClockAndUnit extends StatelessWidget {
  const _ClockAndUnit();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: .start,
    children: [
      AndroidClock(
        style: TextStyle(
          fontFamily: SiteFonts.saira,
          fontSize: 196,
          fontWeight: .w300,
          fontVariations: [.width(88)],
          letterSpacing: -6,
          height: 1,
        ),
      ),
      SizedBox(height: 22),
      _Date(),
      Spacer(),
      Text(
        LauncherContent.unitName,
        style: TextStyle(fontSize: 34, fontWeight: .w700),
      ),
      SizedBox(height: 4),
      Text(
        LauncherContent.companyName,
        style: TextStyle(fontSize: 28, color: Color(0xFFF2DCCB)),
      ),
    ],
  );
}

class _Date extends HookWidget {
  const _Date();

  @override
  Widget build(BuildContext context) => Text(
    MaterialLocalizations.of(context).formatMediumDate(useCurrentMinute()),
    style: const TextStyle(fontSize: 34, fontWeight: .w500),
  );
}

class _AppGrid extends StatelessWidget {
  const _AppGrid({required this.hasBeenSeen});

  final bool hasBeenSeen;

  static const _columnCount = 3;
  static const _columnWidth = 180.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _columnCount * _columnWidth,
    child: Wrap(
      runSpacing: 34,
      children: [
        for (final (index, app) in LauncherContent.restoredApps.indexed)
          SizedBox(
            width: _columnWidth,
            child: RestoredAppTile(
              app,
              order: index,
              hasAnimationStarted: hasBeenSeen,
            ),
          ),
        for (final app in LauncherContent.systemApps)
          SizedBox(width: _columnWidth, child: AppTile(app, fill: 1)),
      ],
    ),
  );
}

@TabletScreenPreview('LauncherScreen')
Widget launcherScreenPreview() => const LauncherScreen(hasBeenSeen: true);
