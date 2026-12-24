import 'package:material_ui/material_ui.dart';

import 'launcher_content.dart';

class AppTile extends StatelessWidget {
  const AppTile(this.app, {super.key});

  final LauncherApp app;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 14,
    children: [
      SizedBox.square(
        dimension: 136,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: app.tileColor,
            borderRadius: .circular(40),
          ),
          child: Icon(app.icon, size: 68, color: app.iconColor),
        ),
      ),
      Text(app.name, style: const TextStyle(fontSize: 25, fontWeight: .w600)),
    ],
  );
}
