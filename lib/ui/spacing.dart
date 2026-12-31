/// The site's spacing, in logical pixels.
abstract final class SiteSpacing {
  /// Rules and ticks.
  static const hairline = 1.0;

  /// A pixel of the page's pixel art: the panels and the section dividers.
  /// Can differ from the background scene's pixel.
  static const pixel = 2.0;

  /// The gap between the ticks of a scale.
  static const tickGap = 6.0;

  /// The smaller gap inside instruments and labels.
  static const xs = 8.0;

  /// The larger gap inside instruments and labels.
  static const sm = 12.0;

  /// The space between the window's edge and the reading screen.
  static const gutter = 16.0;

  /// The space between paragraphs.
  static const paragraph = 16.0;

  /// The space between a heading and the text under it.
  static const headingGap = 28.0;

  /// The most space between the highest body and the row of body titles
  /// above it. Smaller bodies get less.
  static const titleRow = 52.0;

  /// The space between two columns of a section.
  static const columnGap = 40.0;

  /// The space between the entries of a section.
  static const entryGap = 56.0;

  /// The space between the reading screen's edge and its text.
  static const readerPad = 40.0;
  static const readerTopPad = 30.0;

  /// The space between sections.
  static const sectionGap = 88.0;

  static const firstLineMaxWidth = 480.0;

  static const bodyTextMaxWidth = 680.0;
}
