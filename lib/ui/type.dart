import 'package:material_ui/material_ui.dart';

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
    required this.ownerName,
    required this.sectionHeading,
    required this.entryHeading,
    required this.firstLine,
    required this.welcome,
    required this.body,
    required this.entryDetails,
    required this.roleLabel,
    required this.listLabel,
    required this.bodyTitle,
    required this.bodyDescriptor,
  });

  SiteType._(WidthClass widthClass)
    : this(
        ownerName: _saira(
          size: widthClass.isCompact ? 34 : 44,
          weight: 700,
          width: 115,
          letterSpacing: widthClass.isCompact ? -0.17 : -0.22,
          color: SiteColors.lampWhite,
        ),
        sectionHeading: _saira(
          size: widthClass.isCompact ? 46 : 64,
          weight: 700,
          width: 118,
          letterSpacing: widthClass.isCompact ? -0.46 : -0.64,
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
        welcome: _atkinson(size: widthClass.isCompact ? 17 : 19, height: 1.5),
        body: _atkinson(size: 18, height: 1.6),
        entryDetails: _atkinson(
          size: 15,
          height: 1.5,
          color: SiteColors.dialGray,
        ),
        roleLabel: _saira(
          size: 15,
          weight: 600,
          height: 1.2,
          letterSpacing: 1.05,
          color: SiteColors.dialGray,
        ),
        listLabel: _saira(
          size: 14,
          weight: 600,
          height: 1.2,
          letterSpacing: 0.56,
          color: SiteColors.dialGray,
        ),
        bodyTitle: _saira(
          size: widthClass == WidthClass.large ? 16 : 14,
          weight: 600,
          width: 108,
          letterSpacing: widthClass == WidthClass.large ? 1.12 : 0.98,
          color: SiteColors.signalAmber,
        ),
        bodyDescriptor: _atkinson(
          size: widthClass.isCompact ? 12.5 : 13.5,
          height: 1.2,
          color: SiteColors.dialGray,
        ),
      );

  static final _typesByWidthClass = {
    for (final widthClass in WidthClass.values)
      widthClass: SiteType._(widthClass),
  };

  static SiteType of(WidthClass widthClass) => _typesByWidthClass[widthClass]!;

  final TextStyle ownerName;
  final TextStyle sectionHeading;
  final TextStyle entryHeading;
  final TextStyle firstLine;
  final TextStyle welcome;
  final TextStyle body;

  /// Client, years and platforms under an entry heading.
  final TextStyle entryDetails;

  final TextStyle roleLabel;

  /// The terms of a list, such as the contact list.
  final TextStyle listLabel;

  /// The titles of the bodies on the Landing.
  final TextStyle bodyTitle;

  /// The line under a body title.
  final TextStyle bodyDescriptor;

  @override
  SiteType copyWith({
    TextStyle? ownerName,
    TextStyle? sectionHeading,
    TextStyle? entryHeading,
    TextStyle? firstLine,
    TextStyle? welcome,
    TextStyle? body,
    TextStyle? entryDetails,
    TextStyle? roleLabel,
    TextStyle? listLabel,
    TextStyle? bodyTitle,
    TextStyle? bodyDescriptor,
  }) => SiteType(
    ownerName: ownerName ?? this.ownerName,
    sectionHeading: sectionHeading ?? this.sectionHeading,
    entryHeading: entryHeading ?? this.entryHeading,
    firstLine: firstLine ?? this.firstLine,
    welcome: welcome ?? this.welcome,
    body: body ?? this.body,
    entryDetails: entryDetails ?? this.entryDetails,
    roleLabel: roleLabel ?? this.roleLabel,
    listLabel: listLabel ?? this.listLabel,
    bodyTitle: bodyTitle ?? this.bodyTitle,
    bodyDescriptor: bodyDescriptor ?? this.bodyDescriptor,
  );

  @override
  SiteType lerp(SiteType? other, double t) {
    if (other == null) return this;
    TextStyle mix(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return SiteType(
      ownerName: mix(ownerName, other.ownerName),
      sectionHeading: mix(sectionHeading, other.sectionHeading),
      entryHeading: mix(entryHeading, other.entryHeading),
      firstLine: mix(firstLine, other.firstLine),
      welcome: mix(welcome, other.welcome),
      body: mix(body, other.body),
      entryDetails: mix(entryDetails, other.entryDetails),
      roleLabel: mix(roleLabel, other.roleLabel),
      listLabel: mix(listLabel, other.listLabel),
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
}
