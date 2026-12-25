import 'package:material_ui/material_ui.dart';

class ScreenTimeTheme extends StatelessWidget {
  const ScreenTimeTheme({super.key, required this.child});

  final Widget child;

  static const darkInk = Color(0xFF0B1F3A);
  static const childColor = Color(0xFFFFC21A);
  static const mutedBlue = Color(0xFF7F93C9);

  static const _night = Color(0xFF101A33);
  static const _ink = Color(0xFFEEF4FF);

  static const _colors = ColorScheme.dark(
    primary: _ink,
    onPrimary: _night,
    secondaryContainer: _ink,
    onSecondaryContainer: _night,
    surface: _night,
    onSurface: _ink,
    onSurfaceVariant: Color(0xFFB4C3E6),
    surfaceContainer: Color(0xFF080D1C),
    surfaceContainerHigh: Color(0xFF223258),
    surfaceContainerHighest: Color(0xFF34477A),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData(
      platform: Theme.of(context).platform,
      colorScheme: _colors,
      // Show a press on a tab in a middle tone, because it must show on both
      // the selected tab's light pill and the dark bar.
      splashColor: mutedBlue.withValues(alpha: 0.4),
      highlightColor: Colors.transparent,
      appBarTheme: AppBarThemeData(
        surfaceTintColor: Colors.transparent,
        shadowColor: _colors.shadow,
      ),
      cardTheme: CardThemeData(
        color: _colors.surfaceContainerHigh,
        elevation: 0,
        margin: .zero,
        shape: RoundedRectangleBorder(borderRadius: .circular(26)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const .fromHeight(48),
          textStyle: const TextStyle(fontSize: 16, fontWeight: .w700),
        ),
      ),
    ),
    child: child,
  );
}
