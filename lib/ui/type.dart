import 'package:material_ui/material_ui.dart';

import '../scene/pixel_art/sky/sky_look.dart';
import '../viewport/window_size.dart';
import 'colors.dart';

/// The font families that `pubspec.yaml` bundles.
abstract final class SiteFonts {
  static const saira = 'Saira';
  static const atkinson = 'Atkinson Hyperlegible Next';
}

/// The site's type styles for one set of window widths.
class SiteType extends ThemeExtension<SiteType> {
  const SiteType({
    required this.sectionHeading,
    required this.entryHeading,
    required this.firstLine,
    required this.body,
    required this.entryDetails,
    required this.listLabel,
    required this.cvSectionHeading,
    required this.bodyTitle,
    required this.bodyDescriptor,
  });

  SiteType._(WidthClass widthClass)
    : this(
        sectionHeading: _saira(
          size: widthClass.sectionHeadingSize,
          weight: 700,
          width: 118,
          letterSpacing: -0.01 * widthClass.sectionHeadingSize,
          color: SiteColors.lampWhite,
        ),
        entryHeading: _saira(
          size: widthClass.isCompact ? 25 : 30,
          weight: 650,
          width: 105,
          height: 1.2,
          color: SiteColors.lampWhite,
        ),
        firstLine: _atkinson(
          size: widthClass.isCompact ? 20 : 22,
          height: 1.5,
          color: SiteColors.lampWhite,
        ),
        body: _atkinson(size: 18, height: 1.6),
        entryDetails: _atkinson(
          size: 15,
          height: 1.5,
          color: SiteColors.dialGray,
        ),
        listLabel: _saira(
          size: 14,
          weight: 600,
          height: 1.2,
          letterSpacing: 0.56,
          color: SiteColors.dialGray,
        ),
        cvSectionHeading: _saira(
          size: 16,
          weight: 600,
          width: 108,
          letterSpacing: 1.12,
          color: SiteColors.lampWhite,
        ),
        bodyTitle: _saira(
          size: widthClass == WidthClass.large ? 16 : 14,
          weight: 600,
          width: 108,
          letterSpacing: widthClass == WidthClass.large ? 1.12 : 0.98,
          color: SiteColors.signalAmber,
        ).copyWith(shadows: _titleHalo),
        bodyDescriptor: _atkinson(
          size: widthClass.isCompact ? 12.5 : 13.5,
          height: 1.2,
          color: SiteColors.softCream,
        ).copyWith(shadows: _titleHalo),
      );

  static final _typesByWidthClass = {
    for (final widthClass in WidthClass.values)
      widthClass: SiteType._(widthClass),
  };

  static const _haloBlurRadius = 8.0;

  /// How far the halo of a body's title and descriptor reaches out of their
  /// letters, in logical pixels.
  static const titleHaloReach = 3 * _haloBlurRadius;

  // Repeat the shadow to make it darker, because a Shadow has no setting for
  // that. A single one is too faint over the lightest clouds.
  static final _titleHalo = List.filled(
    4,
    const Shadow(color: emptySkyColor, blurRadius: _haloBlurRadius),
  );

  static SiteType of(WidthClass widthClass) => _typesByWidthClass[widthClass]!;

  final TextStyle sectionHeading;
  final TextStyle entryHeading;
  final TextStyle firstLine;
  final TextStyle body;

  /// Client, years and platforms under an entry heading.
  final TextStyle entryDetails;

  /// The labels of a list's items, such as the contact links.
  final TextStyle listLabel;

  final TextStyle cvSectionHeading;

  /// The titles of the bodies on the Landing.
  final TextStyle bodyTitle;

  /// The line under a body title.
  final TextStyle bodyDescriptor;

  @override
  SiteType copyWith({
    TextStyle? sectionHeading,
    TextStyle? entryHeading,
    TextStyle? firstLine,
    TextStyle? body,
    TextStyle? entryDetails,
    TextStyle? listLabel,
    TextStyle? cvSectionHeading,
    TextStyle? bodyTitle,
    TextStyle? bodyDescriptor,
  }) => SiteType(
    sectionHeading: sectionHeading ?? this.sectionHeading,
    entryHeading: entryHeading ?? this.entryHeading,
    firstLine: firstLine ?? this.firstLine,
    body: body ?? this.body,
    entryDetails: entryDetails ?? this.entryDetails,
    listLabel: listLabel ?? this.listLabel,
    cvSectionHeading: cvSectionHeading ?? this.cvSectionHeading,
    bodyTitle: bodyTitle ?? this.bodyTitle,
    bodyDescriptor: bodyDescriptor ?? this.bodyDescriptor,
  );

  @override
  SiteType lerp(SiteType? other, double t) {
    if (other == null) return this;
    TextStyle mix(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return SiteType(
      sectionHeading: mix(sectionHeading, other.sectionHeading),
      entryHeading: mix(entryHeading, other.entryHeading),
      firstLine: mix(firstLine, other.firstLine),
      body: mix(body, other.body),
      entryDetails: mix(entryDetails, other.entryDetails),
      listLabel: mix(listLabel, other.listLabel),
      cvSectionHeading: mix(cvSectionHeading, other.cvSectionHeading),
      bodyTitle: mix(bodyTitle, other.bodyTitle),
      bodyDescriptor: mix(bodyDescriptor, other.bodyDescriptor),
    );
  }
}

extension SiteTypeOfContext on BuildContext {
  SiteType get type => Theme.of(this).extension<SiteType>()!;
}

TextStyle _saira({
  required double size,
  required int weight,
  required Color color,
  double width = 100,
  double letterSpacing = 0,
  double height = 1,
}) => TextStyle(
  fontFamily: SiteFonts.saira,
  fontSize: size,
  fontWeight: FontWeight(weight),
  fontVariations: [FontVariation.width(width)],
  letterSpacing: letterSpacing,
  height: height,
  color: color,
);

TextStyle _atkinson({
  required double size,
  required double height,
  Color color = SiteColors.readingCream,
}) => TextStyle(
  fontFamily: SiteFonts.atkinson,
  fontSize: size,
  fontWeight: FontWeight.w400,
  height: height,
  color: color,
);

extension on WidthClass {
  bool get isCompact => this == WidthClass.compact;

  double get sectionHeadingSize => switch (this) {
    .compact => 36,
    .medium => 60,
    // Keep headings smaller than in a medium window, because the panel's text
    // is narrower than a card's.
    .expanded => 50,
    .large => 64,
  };
}
