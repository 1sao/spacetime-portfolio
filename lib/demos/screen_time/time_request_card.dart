import 'package:material_ui/material_ui.dart';

import 'screen_time_content.dart';

class TimeRequestCard extends StatelessWidget {
  const TimeRequestCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Card(
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            const Text(
              ScreenTimeContent.request,
              style: TextStyle(fontSize: 18, height: 1.2, fontWeight: .w700),
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.surfaceContainerHighest,
                      foregroundColor: colors.onSurface,
                    ),
                    child: const Text(ScreenTimeContent.declineRequest),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: FilledButton(
                    onPressed: () {},
                    child: const Text(ScreenTimeContent.grantRequest),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
