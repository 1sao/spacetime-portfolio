import 'package:material_ui/material_ui.dart';

/// The words and numbers of the screen time demo, and the apps that the child
/// used today.
abstract final class ScreenTimeContent {
  static const note = "Artist's rendition";
  static const semanticLabel = 'A phone with a parental control app';

  static const childName = 'Leo';
  static const childInitial = 'L';
  static const childLocation = 'At $currentPlace, 5 min ago';

  static const dailyLimitInMinutes = 120;
  static const minutesLeftLabel = 'min left';

  static const request = 'Leo asks for 15 more minutes';
  static const declineRequest = 'Not now';
  static const grantRequest = 'Give 15 min';

  static const today = 'Today';

  static const weekTitle = 'This week';
  static const earlierDays = [
    (day: 'S', minutesUsed: 120),
    (day: 'M', minutesUsed: 70),
    (day: 'T', minutesUsed: 60),
    (day: 'W', minutesUsed: 84),
    (day: 'T', minutesUsed: 75),
    (day: 'F', minutesUsed: 95),
  ];

  static const placesTitle = 'Places today';
  static const earlierPlaces = [
    (place: 'Home', stay: '12 h 45 min'),
    (place: 'Marineris co-op store', stay: '30 min'),
  ];
  static const currentPlace = "Grandma's";
  static const currentStay = 'Now';

  static const mapTab = 'Map';
  static const scheduleTab = 'Schedule';

  static const apps = [
    UsedApp(
      name: 'Outer Wilds',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFFF8A66),
      minutesUsed: 44,
    ),
    UsedApp(
      name: 'Videos',
      icon: Icons.play_arrow_rounded,
      color: Color(0xFF6F9BFF),
      minutesUsed: 40,
    ),
    UsedApp(
      name: 'Drawing',
      icon: Icons.edit_rounded,
      color: Color(0xFFFFC21A),
      minutesUsed: 21,
    ),
  ];
}

class UsedApp {
  const UsedApp({
    required this.name,
    required this.icon,
    required this.color,
    required this.minutesUsed,
  });

  final String name;
  final IconData icon;
  final Color color;
  final int minutesUsed;
}
