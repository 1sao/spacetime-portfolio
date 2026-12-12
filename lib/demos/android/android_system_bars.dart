import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

/// Android's status bar and gesture bar over [child], edge to edge, in the
/// theme's ink.
///
/// [child] fills the whole screen and paints its own background under the
/// bars. It gets the bars' heights as `MediaQuery` padding.
class AndroidSystemBars extends StatelessWidget {
  const AndroidSystemBars({super.key, required this.child});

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
          child: _StatusBar(ink: ink),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _gestureBarHeight,
          child: _GestureBar(ink: ink),
        ),
      ],
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.ink});

  final Color ink;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 4,
    children: [
      _Clock(
        style: TextStyle(
          color: ink,
          fontSize: 13,
          fontWeight: .w500,
          letterSpacing: 0.2,
        ),
      ),
      const Spacer(),
      for (final icon in const [
        Icons.wifi,
        Icons.signal_cellular_alt,
        Icons.battery_5_bar,
      ])
        Icon(icon, size: 15, color: ink),
    ],
  );
}

/// The visitor's time in hours and minutes, as Android's status bar shows
/// it.
class _Clock extends HookWidget {
  const _Clock({required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final time = useState(DateTime.now());
    useEffect(() {
      final nextMinuteTimer = Timer(
        time.value.untilNextMinute,
        () => time.value = DateTime.now(),
      );
      return nextMinuteTimer.cancel;
    }, [time.value]);
    final timeOfDay = TimeOfDay.fromDateTime(time.value);
    final localizations = MaterialLocalizations.of(context);
    return Text(
      '${localizations.formatHour(timeOfDay)}:'
      '${localizations.formatMinute(timeOfDay)}',
      style: style,
    );
  }
}

class _GestureBar extends StatelessWidget {
  const _GestureBar({required this.ink});

  final Color ink;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 108,
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ink.withValues(alpha: 0.75),
          borderRadius: .circular(2),
        ),
      ),
    ),
  );
}

extension on DateTime {
  Duration get untilNextMinute =>
      const Duration(minutes: 1) -
      Duration(
        seconds: second,
        milliseconds: millisecond,
        microseconds: microsecond,
      );
}
