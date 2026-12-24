import 'package:material_ui/material_ui.dart';

import '../viewport/window_size.dart';
import 'colors.dart';
import 'type.dart';

ThemeData siteTheme(WidthClass widthClass) {
  final type = SiteType.of(widthClass);
  return ThemeData(
    colorScheme: const ColorScheme.dark(
      primary: SiteColors.signalAmber,
      surface: SiteColors.deepSpace,
      onSurface: SiteColors.readingCream,
      outlineVariant: SiteColors.dividerLine,
    ),
    scaffoldBackgroundColor: SiteColors.deepSpace,
    cardColor: SiteColors.panel,
    highlightColor: SiteColors.linkDividerLine,
    // The site's own widgets use [SiteType]. Flutter's widgets, such as the
    // license page, use these styles.
    textTheme: ThemeData(brightness: Brightness.dark).textTheme
        .apply(
          fontFamily: SiteFonts.atkinson,
          bodyColor: SiteColors.readingCream,
          displayColor: SiteColors.lampWhite,
        )
        .copyWith(
          headlineSmall: type.entryHeading,
          titleLarge: type.entryHeading,
          titleSmall: type.entryDetails,
          bodyMedium: type.body,
          bodySmall: type.entryDetails,
        ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: type.body.copyWith(color: SiteColors.lampWhite),
      subtitleTextStyle: type.entryDetails,
    ),
    textSelectionTheme: TextSelectionThemeData(
      // Flutter paints the selection behind the text and cannot recolor the
      // selected text.
      selectionColor: SiteColors.signalAmber.withValues(alpha: 0.4),
    ),
    extensions: [type],
  );
}
