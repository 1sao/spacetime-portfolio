import 'package:material_ui/material_ui.dart';

/// The loyalty app's theme over [child], made from its brand color.
class LoyaltyTheme extends StatelessWidget {
  const LoyaltyTheme({super.key, required this.child});

  final Widget child;

  static const _brandColor = Color(0xFF17703F);
  static const _cardCornerRadius = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: _brandColor);
    return Theme(
      data: ThemeData(
        platform: Theme.of(context).platform,
        colorScheme: colors,
        // Show a press with only a faint ripple, because the ripple is over a
        // card's words and icons. Flutter's default gray makes them hard to
        // read.
        splashColor: colors.onSurface.withValues(alpha: 0.12),
        highlightColor: Colors.transparent,
        appBarTheme: AppBarThemeData(
          backgroundColor: colors.surface,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 3,
          shadowColor: colors.shadow,
        ),
        cardTheme: CardThemeData(
          color: colors.surfaceContainerHighest,
          elevation: 0,
          margin: .zero,
          clipBehavior: .antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: .circular(_cardCornerRadius),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(height: 72),
      ),
      child: child,
    );
  }
}
