import 'package:material_ui/material_ui.dart';

/// The loyalty app's theme over [child], made from its brand color.
class LoyaltyTheme extends StatelessWidget {
  const LoyaltyTheme({super.key, required this.child});

  final Widget child;

  static const _brandColor = Color(0xFF17703F);

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData(
      platform: Theme.of(context).platform,
      colorScheme: .fromSeed(seedColor: _brandColor),
    ),
    child: child,
  );
}
