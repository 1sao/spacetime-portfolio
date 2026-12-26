import 'package:material_ui/material_ui.dart';

import 'screen_time_content.dart';
import 'screen_time_theme.dart';

/// Names the app of each segment on the ring, by the segment's icon and color.
class AppLegend extends StatelessWidget {
  const AppLegend({super.key, required this.apps});

  final List<UsedApp> apps;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: .center,
    spacing: 18,
    runSpacing: 8,
    children: [
      for (final app in apps)
        Row(
          mainAxisSize: .min,
          spacing: 7,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: app.color,
                borderRadius: .circular(8),
              ),
              child: SizedBox.square(
                dimension: 24,
                child: Icon(app.icon, size: 17, color: ScreenTimeTheme.darkInk),
              ),
            ),
            Text(
              app.name,
              style: const TextStyle(fontSize: 15, fontWeight: .w600),
            ),
          ],
        ),
    ],
  );
}
