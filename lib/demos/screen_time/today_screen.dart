import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../android/android_navigation_tab.dart';
import '../android/android_system_bars.dart';
import 'app_legend.dart';
import 'places_card.dart';
import 'screen_time_content.dart';
import 'screen_time_ring.dart';
import 'screen_time_theme.dart';
import 'time_request_card.dart';
import 'week_card.dart';

/// The screen on which a parent sees the child's day.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenTimeTheme(
    child: AndroidSystemBars(
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 54,
          titleSpacing: 20,
          title: const _ChildHeader(),
        ),
        body: ListView(
          padding: const .fromLTRB(16, 4, 16, 16),
          children: const [
            Center(
              child: ScreenTimeRing(
                apps: ScreenTimeContent.apps,
                limitInMinutes: ScreenTimeContent.dailyLimitInMinutes,
              ),
            ),
            SizedBox(height: 14),
            AppLegend(apps: ScreenTimeContent.apps),
            SizedBox(height: 18),
            TimeRequestCard(),
            SizedBox(height: 12),
            WeekCard(),
            SizedBox(height: 12),
            PlacesCard(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          height: 72,
          destinations: const [
            AndroidNavigationTab(
              label: ScreenTimeContent.today,
              icon: Icons.donut_large_rounded,
              isSelected: true,
            ),
            AndroidNavigationTab(
              label: ScreenTimeContent.mapTab,
              icon: Icons.map_outlined,
            ),
            AndroidNavigationTab(
              label: ScreenTimeContent.scheduleTab,
              icon: Icons.schedule_rounded,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ChildHeader extends StatelessWidget {
  const _ChildHeader();

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      const CircleAvatar(
        radius: 22,
        backgroundColor: ScreenTimeTheme.childColor,
        foregroundColor: ScreenTimeTheme.darkInk,
        child: Text(
          ScreenTimeContent.childInitial,
          style: TextStyle(fontSize: 20, fontWeight: .w800),
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: .start,
          children: [
            const Text(
              ScreenTimeContent.childName,
              style: TextStyle(fontSize: 23, height: 1.1, fontWeight: .w800),
            ),
            const SizedBox(height: 2),
            Text(
              ScreenTimeContent.childLocation,
              style: TextStyle(
                color: ColorScheme.of(context).onSurfaceVariant,
                fontSize: 14,
                height: 1.1,
                fontWeight: .w500,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

@PhoneScreenPreview('TodayScreen')
Widget todayScreenPreview() => const TodayScreen();
