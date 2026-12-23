import '../range.dart';

/// The numbers that place the scene's cameras. The debug panel has a slider
/// for each. To change the site, change the initial value.
enum CameraSetting {
  /// How much the Landing zooms in past the framing that fits its line of
  /// bodies, so that the hole and the bodies have more art pixels.
  landingZoom(.landing, 'zoom', 1.12, Range(0.7, 1.6)),

  /// In rad. The bodies stay in one line.
  landingElevation(.landing, 'elevation', 0.08, Range(-0.6, 0.6)),
  landingDistance(.landing, 'distance', 36, Range(24, 70)),

  /// Where the hole shows, as fractions of the screen's width and height.
  landingRowX(.landingRow, 'x', 0.5, Range(0.3, 0.7)),
  landingRowY(.landingRow, 'y', 0.32, Range(0.1, 0.7)),
  landingColumnX(.landingColumn, 'x', 0.3, Range(0.1, 0.7)),
  landingColumnY(.landingColumn, 'y', 0.36, Range(0.1, 0.7)),

  /// The focal length, as a fraction of the screen's height.
  landingColumnZoom(.landingColumn, 'column zoom', 0.56, Range(0.3, 1)),

  /// A body's distance is in body radii. Its lift is in rad: how much higher
  /// the camera stands than where it shows the hole at the hole's place. An
  /// orbit time is where the bodies are in their orbits: at 0, in one line.
  aboutDistance(.about, 'distance', 7.2, Range(4, 12)),
  aboutLift(.about, '+ elevation', 0, Range(-0.6, 0.6)),
  aboutOrbitTime(.about, 'orbit time', -1.6, Range(-6, 20)),
  workDistance(.work, 'distance', 7.2, Range(4, 12)),
  workLift(.work, '+ elevation', 0, Range(-0.6, 0.6)),
  workOrbitTime(.work, 'orbit time', 6.6, Range(-6, 20)),
  personalDistance(.personal, 'distance', 7.2, Range(4, 16)),
  personalLift(.personal, '+ elevation', 0, Range(-0.6, 0.6)),
  personalOrbitTime(.personal, 'orbit time', 16.2, Range(-6, 20)),
  contactDistance(.contact, 'distance', 7.2, Range(4, 12)),
  contactLift(.contact, '+ elevation', 0, Range(-0.6, 0.6)),
  contactOrbitTime(.contact, 'orbit time', 11.6, Range(-6, 20)),

  /// In rad.
  creditsElevation(.credits, 'elevation', 0.13, Range(-0.8, 0.8)),
  creditsDistance(.credits, 'distance', 15, Range(10, 40)),
  creditsOrbitTime(.credits, 'orbit time', 1.6, Range(-6, 20)),

  /// How far right of a body's place the hole shows, as a fraction of the
  /// screen's width.
  creditsShift(.credits, 'x shift', 0.04, Range(-0.2, 0.2)),

  /// Where a body shows between the panel (0) and the window's edge (1).
  bodyX(.besidePanel, 'body x', 0.5, Range(0.2, 0.8)),
  bodyY(.besidePanel, 'body y', 0.5, Range(0.2, 0.8)),

  /// How far right of the panel's edge the hole shows behind a body, as a
  /// fraction of the screen's width.
  holeX(.besidePanel, 'hole x', 0, Range(-0.1, 0.4)),
  holeY(.besidePanel, 'hole y', 0.62, Range(0.2, 0.9)),

  /// Where the hole shows from a body: right and up, in focal lengths.
  cardsHoleX(.betweenCards, 'hole x', 0, Range(-0.4, 0.4)),
  cardsHoleY(.betweenCards, 'hole y', -0.3, Range(-0.4, 0.4));

  const CameraSetting(this.group, this.label, this.initial, this.range);

  final CameraSettingGroup group;
  final String label;
  final double initial;
  final Range range;
}

/// The part of the page that a [CameraSetting] changes.
enum CameraSettingGroup {
  landing,
  landingRow,
  landingColumn,
  about,
  work,
  personal,
  contact,
  credits,
  besidePanel,
  betweenCards,
}

/// The value of each [CameraSetting].
class CameraSettings {
  const CameraSettings([this.changed = const {}]);

  /// The settings that are not at their initial value.
  final Map<CameraSetting, double> changed;

  double operator [](CameraSetting setting) =>
      changed[setting] ?? setting.initial;

  CameraSettings copyWith(CameraSetting setting, double value) =>
      CameraSettings({
        for (final MapEntry(:key, :value) in changed.entries)
          if (key != setting) key: value,
        if (value != setting.initial) setting: value,
      });
}
