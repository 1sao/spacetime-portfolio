import 'package:material_ui/material_ui.dart';

import 'dashboard_card.dart';
import 'screen_time_content.dart';
import 'screen_time_theme.dart';

class PlacesCard extends StatelessWidget {
  const PlacesCard({super.key});

  static const _lineWidth = 3.0;

  @override
  Widget build(BuildContext context) => DashboardCard(
    title: ScreenTimeContent.placesTitle,
    child: Stack(
      children: [
        Positioned(
          left: (_Stop._dotSpace - _lineWidth) / 2,
          top: _Stop._height / 2,
          bottom: _Stop._height / 2,
          width: _lineWidth,
          child: ColoredBox(
            color: ColorScheme.of(context).surfaceContainerHighest,
          ),
        ),
        Column(
          children: [
            for (final (:place, :stay) in ScreenTimeContent.earlierPlaces)
              _Stop(place: place, stay: stay),
            const _Stop(
              place: ScreenTimeContent.currentPlace,
              stay: ScreenTimeContent.currentStay,
              isCurrent: true,
            ),
          ],
        ),
      ],
    ),
  );
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.place,
    required this.stay,
    this.isCurrent = false,
  });

  final String place;
  final String stay;
  final bool isCurrent;

  static const _height = 38.0;
  static const _dotSpace = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return SizedBox(
      height: _height,
      child: Row(
        children: [
          SizedBox(
            width: _dotSpace,
            child: Icon(
              Icons.circle,
              size: isCurrent ? 20 : 12,
              color: isCurrent
                  ? ScreenTimeTheme.childColor
                  : ScreenTimeTheme.mutedBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              place,
              style: const TextStyle(fontSize: 16, fontWeight: .w600),
            ),
          ),
          Text(
            stay,
            style: TextStyle(
              color: isCurrent ? colors.onSurface : colors.onSurfaceVariant,
              fontSize: 14,
              fontWeight: isCurrent ? .w700 : .w500,
            ),
          ),
        ],
      ),
    );
  }
}
