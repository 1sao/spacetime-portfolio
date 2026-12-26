import 'package:material_ui/material_ui.dart';

import 'launcher_content.dart';

class AppTile extends StatelessWidget {
  const AppTile(this.app, {super.key, required this.fill});

  final LauncherApp app;

  /// How much of the tile has the app's colors, from the bottom up: 0 is
  /// nothing, 1 is the whole tile. The rest is dark.
  final double fill;

  static const _unfilledColor = Color(0xF01C110C);

  @override
  Widget build(BuildContext context) => Column(
    spacing: 14,
    children: [
      Stack(
        alignment: .bottomCenter,
        children: [
          if (fill < 1)
            _TileFace(
              icon: app.icon,
              tileColor: _unfilledColor,
              iconColor: Colors.white,
            ),
          ClipRect(
            child: Align(
              alignment: .bottomCenter,
              heightFactor: fill,
              child: _TileFace(
                icon: app.icon,
                tileColor: app.tileColor,
                iconColor: app.iconColor,
              ),
            ),
          ),
        ],
      ),
      Text(app.name, style: const TextStyle(fontSize: 25, fontWeight: .w600)),
    ],
  );
}

class _TileFace extends StatelessWidget {
  const _TileFace({
    required this.icon,
    required this.tileColor,
    required this.iconColor,
  });

  final IconData icon;
  final Color tileColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 136,
    child: DecoratedBox(
      decoration: BoxDecoration(color: tileColor, borderRadius: .circular(40)),
      child: Icon(icon, size: 68, color: iconColor),
    ),
  );
}
