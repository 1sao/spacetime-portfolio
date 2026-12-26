import 'package:material_ui/material_ui.dart';

import 'dashboard_card.dart';
import 'screen_time_content.dart';
import 'screen_time_theme.dart';

/// The screen time of the last seven days, with a bar for each day. Today's
/// bar has a part for each app, in the same color as on the ring.
class WeekCard extends StatelessWidget {
  const WeekCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return DashboardCard(
      title: ScreenTimeContent.weekTitle,
      child: Row(
        mainAxisAlignment: .spaceBetween,
        crossAxisAlignment: .end,
        children: [
          for (final (:day, :minutesUsed) in ScreenTimeContent.earlierDays)
            _DayBar(
              day: day,
              dayColor: colors.onSurfaceVariant,
              parts: [(minutes: minutesUsed, color: ScreenTimeTheme.mutedBlue)],
            ),
          _DayBar(
            day: ScreenTimeContent.today,
            dayColor: colors.onSurface,
            parts: [
              for (final app in ScreenTimeContent.apps)
                (minutes: app.minutesUsed, color: app.color),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.dayColor,
    required this.parts,
  });

  final String day;
  final Color dayColor;

  /// The bar's parts, from the bottom up.
  final List<({int minutes, Color color})> parts;

  static const _width = 32.0;
  static const _heightPerMinute = 0.7;

  @override
  Widget build(BuildContext context) {
    final totalMinutes = parts.fold(0, (total, part) => total + part.minutes);
    return Column(
      spacing: 6,
      children: [
        SizedBox(
          width: _width,
          height: totalMinutes * _heightPerMinute,
          child: Column(
            crossAxisAlignment: .stretch,
            verticalDirection: .up,
            spacing: 2,
            children: [
              for (final (:minutes, :color) in parts)
                Expanded(
                  flex: minutes,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: .circular(6),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Text(
          day,
          style: TextStyle(color: dayColor, fontSize: 13, fontWeight: .w600),
        ),
      ],
    );
  }
}
