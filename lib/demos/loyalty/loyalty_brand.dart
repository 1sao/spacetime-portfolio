import 'package:material_ui/material_ui.dart';

import '../../ui/type.dart';
import 'loyalty_look.dart';

enum LoyaltyBrand {
  marineris(shortName: 'Marineris', fullName: 'Marineris co-op'),
  sagittarius(shortName: 'Sagittarius', fullName: 'Sagittarius Market'),
  orion(shortName: 'Orion', fullName: 'Orion Pantry');

  const LoyaltyBrand({required this.shortName, required this.fullName});

  final String shortName;
  final String fullName;

  BrandStyle get style => switch (this) {
    .marineris => _marineris,
    .sagittarius => _sagittarius,
    .orion => _orion,
  };
}

/// What sets one brand of the loyalty app apart from the others.
class BrandStyle {
  const BrandStyle({
    required this.logo,
    required this.colors,
    required this.cardColor,
    required this.cardShape,
    required this.textTheme,
    required this.look,
  });

  final Text logo;
  final ColorScheme colors;
  final Color cardColor;
  final RoundedRectangleBorder cardShape;
  final TextTheme textTheme;
  final LoyaltyLook look;
}

final _marinerisColors = ColorScheme.fromSeed(
  seedColor: const Color(0xFF17703F),
  dynamicSchemeVariant: .fidelity,
);

final _marineris = BrandStyle(
  logo: const Text(
    'marineris co-op',
    style: TextStyle(
      fontFamily: SiteFonts.atkinson,
      fontSize: 26,
      fontWeight: .w800,
      letterSpacing: -1.1,
    ),
  ),
  colors: _marinerisColors,
  cardColor: _marinerisColors.surfaceContainerHighest,
  cardShape: const RoundedRectangleBorder(borderRadius: .all(.circular(16))),
  textTheme: const TextTheme(
    displaySmall: TextStyle(fontWeight: .w700, letterSpacing: -1),
    titleMedium: TextStyle(fontWeight: .w700, letterSpacing: -0.2),
    titleSmall: TextStyle(fontWeight: .w600, letterSpacing: 0.1),
    labelMedium: TextStyle(fontWeight: .w600, letterSpacing: 0.5),
  ),
  look: const LoyaltyLook(couponPaperness: 1, navigationBarFloat: 0),
);

const _sagittariusInk = Color(0xFF1B1600);
const _sagittariusYellow = Color(0xFFFFC629);

final _sagittarius = BrandStyle(
  logo: const Text(
    'SAGITTARIUS MARKET',
    style: TextStyle(
      fontFamily: SiteFonts.saira,
      fontSize: 31,
      fontWeight: .w900,
      fontVariations: [.width(50)],
      letterSpacing: 0.7,
    ),
  ),
  colors: ColorScheme.fromSeed(seedColor: _sagittariusYellow).copyWith(
    surface: _sagittariusYellow,
    onSurface: _sagittariusInk,
    onSurfaceVariant: const Color(0xFF4A3F00),
    surfaceContainer: const Color(0xFFF2B705),
    outline: _sagittariusInk,
    outlineVariant: const Color(0xFFB98C00),
    primary: _sagittariusInk,
    onPrimary: _sagittariusYellow,
    primaryContainer: _sagittariusInk,
    onPrimaryContainer: _sagittariusYellow,
    secondaryContainer: Colors.white,
    onSecondaryContainer: _sagittariusInk,
    tertiaryContainer: const Color(0xFFFF8A3D),
    onTertiaryContainer: _sagittariusInk,
    shadow: const Color(0xFF5C4700),
  ),
  cardColor: Colors.white,
  cardShape: const RoundedRectangleBorder(
    borderRadius: .all(.circular(4)),
    side: BorderSide(color: _sagittariusInk, width: 1.5),
  ),
  textTheme: const TextTheme(
    displaySmall: TextStyle(fontWeight: .w800, letterSpacing: -1.6),
    titleMedium: TextStyle(fontWeight: .w800, letterSpacing: -0.4),
    titleSmall: TextStyle(fontWeight: .w800, letterSpacing: -0.2),
    bodyMedium: TextStyle(fontWeight: .w500),
    labelMedium: TextStyle(fontWeight: .w800, letterSpacing: 0.4),
  ),
  look: const LoyaltyLook(couponPaperness: 0, navigationBarFloat: 0),
);

final _orionColors = ColorScheme.fromSeed(
  seedColor: const Color(0xFF3D2F94),
  dynamicSchemeVariant: .fidelity,
);

final _orion = BrandStyle(
  logo: const Text(
    'Orion Pantry',
    style: TextStyle(
      fontFamily: SiteFonts.saira,
      fontSize: 20,
      fontWeight: .w300,
      fontVariations: [.width(125)],
      letterSpacing: 0.4,
    ),
  ),
  colors: _orionColors,
  cardColor: _orionColors.surfaceContainer,
  cardShape: const RoundedRectangleBorder(borderRadius: .all(.circular(28))),
  textTheme: const TextTheme(
    displaySmall: TextStyle(fontWeight: .w300, letterSpacing: 0),
    titleMedium: TextStyle(fontWeight: .w500, letterSpacing: 0.3),
    titleSmall: TextStyle(fontWeight: .w500, letterSpacing: 0.2),
    labelMedium: TextStyle(fontWeight: .w500, letterSpacing: 0.6),
  ),
  look: const LoyaltyLook(couponPaperness: 0, navigationBarFloat: 1),
);
