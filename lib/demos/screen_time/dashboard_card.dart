import 'package:material_ui/material_ui.dart';

/// A card on the today screen, with a [title] above its [child].
class DashboardCard extends StatelessWidget {
  const DashboardCard({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const .all(16),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              height: 1.2,
              fontWeight: .w700,
            ),
          ),
          child,
        ],
      ),
    ),
  );
}
