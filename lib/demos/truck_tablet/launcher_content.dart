import 'package:material_ui/material_ui.dart';

/// The words, icons and app colors of the truck tablet demo.
abstract final class LauncherContent {
  static const note = "Artist's rendition";
  static const semanticLabel = 'A tablet with a home screen for truck drivers';

  static const unitName = 'Unit 42';
  static const companyName = 'Marineris Haulage';

  static const restoredApps = [
    LauncherApp(
      name: 'Navigation',
      icon: Icons.near_me_rounded,
      tileColor: Color(0xFF2F6FDE),
      iconColor: Colors.white,
    ),
    LauncherApp(
      name: 'Taxes',
      icon: Icons.receipt_long_rounded,
      tileColor: Color(0xFFF3E4CC),
      iconColor: Color(0xFF6A2E12),
    ),
    LauncherApp(
      name: 'Logbook',
      icon: Icons.menu_book_rounded,
      tileColor: Color(0xFF1E7F6D),
      iconColor: Colors.white,
    ),
    LauncherApp(
      name: 'Cargo',
      icon: Icons.inventory_2_rounded,
      tileColor: Color(0xFFF2B233),
      iconColor: Color(0xFF3A2500),
    ),
    LauncherApp(
      name: 'Messages',
      icon: Icons.forum_rounded,
      tileColor: Color(0xFF7ED0A7),
      iconColor: Color(0xFF0D3B29),
    ),
    LauncherApp(
      name: 'Documents',
      icon: Icons.description_rounded,
      tileColor: Color(0xFFE4572E),
      iconColor: Colors.white,
    ),
  ];

  static const systemApps = [
    LauncherApp(
      name: 'Updates',
      icon: Icons.system_update_rounded,
      tileColor: Color(0xFF5B3E8F),
      iconColor: Colors.white,
    ),
    LauncherApp(
      name: 'Backup',
      icon: Icons.cloud_done_rounded,
      tileColor: Color(0xFFBFE0F2),
      iconColor: Color(0xFF123C57),
    ),
    LauncherApp(
      name: 'Settings',
      icon: Icons.settings_rounded,
      tileColor: Color(0xFF30363D),
      iconColor: Colors.white,
    ),
  ];
}

/// An app on the launcher's home screen.
class LauncherApp {
  const LauncherApp({
    required this.name,
    required this.icon,
    required this.tileColor,
    required this.iconColor,
  });

  final String name;
  final IconData icon;
  final Color tileColor;
  final Color iconColor;
}
