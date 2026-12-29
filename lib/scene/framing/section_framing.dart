import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../space/camera/camera.dart';
import '../../space/scroll/station_placement.dart';
import '../../space/station/backdrop.dart';
import '../../space/station/framing.dart';
import '../../space/station/screen_point.dart';
import '../../viewport/reading_panel.dart';
import '../../viewport/window_size.dart';
import 'focal_lengths.dart';
import 'reading_screen_geometry.dart';
import 'scene_screen.dart';

final sectionFramingProvider = Provider<SectionFraming>(
  (ref) => SectionFraming.of(
    ref.watch(sceneScreenProvider),
    focalLength: ref.watch(focalLengthsProvider).stations,
  ),
);

/// How the sections' stations frame their bodies and the hole on a screen:
/// beside the reading panel, or between the cards.
sealed class SectionFraming {
  SectionFraming._(this._screen, this._focalLength);

  factory SectionFraming.of(Screen screen, {required double focalLength}) =>
      switch (WidthClass.of(screen.width).sectionLayout) {
        SectionLayout.panel => _BesidePanel(screen, focalLength),
        SectionLayout.cards => _BetweenCards(screen, focalLength),
      };

  final Screen _screen;
  final double _focalLength;

  /// [_bodyFromMiddle] on the screen: right and down, in logical pixels.
  late final _bodyPixelsFromMiddle =
      Vector2(_bodyFromMiddle.x, -_bodyFromMiddle.y) * _focalLength;

  StationPlacement get stationPlacement;

  Framing bodyFraming(int section, ReadingScreenGeometry page) =>
      _framingAt(_bodyPoint(section, page));

  Framing holeFraming(int section, ReadingScreenGeometry page) =>
      _framingAt(_holePoint(section, page));

  /// The hole, as a body's station shows it behind the body.
  Backdrop get backdrop =>
      Backdrop.hole(offsetFromBody: _holeFromMiddle - _bodyFromMiddle);

  Framing _framingAt(ScreenPoint point) =>
      Framing(screenPoint: point, focalLength: _focalLength);

  ScreenPoint _bodyPoint(int section, ReadingScreenGeometry page);

  ScreenPoint _holePoint(int section, ReadingScreenGeometry page);
}

/// Where a body's station shows the body and the hole, from the middle of
/// the scene's visible part: right and up, in focal lengths. The body stands
/// in front of the hole's lower right edge, so the hole's ring and disk show.
final _bodyFromMiddle = Vector2(0.05, -0.13);
final _holeFromMiddle = Vector2(-0.02, 0.07);

/// The scene shows right of the reading panel.
class _BesidePanel extends SectionFraming {
  _BesidePanel(super._screen, super._focalLength) : super._();

  late final _panelRightFraction =
      ReadingPanel.of(_screen.width).right / _screen.width;

  late final _middle = Vector2((_panelRightFraction + 1) / 2, 0.5);

  @override
  StationPlacement get stationPlacement => StationPlacement.besidePanel;

  @override
  ScreenPoint _bodyPoint(int section, ReadingScreenGeometry page) =>
      ScreenPoint.fixed(
        Vector2(
          _middle.x + _bodyPixelsFromMiddle.x / _screen.width,
          _middle.y + _bodyPixelsFromMiddle.y / _screen.height,
        ),
      );

  /// Moves the hole right of the visible part's middle. Without this, the
  /// panel covers more of the wide disk.
  @override
  ScreenPoint _holePoint(int section, ReadingScreenGeometry page) =>
      ScreenPoint.fixed(_middle + Vector2(0.04, 0));
}

/// The sections are cards across the window, and each station shows its
/// subject in the gap above its card.
class _BetweenCards extends SectionFraming {
  _BetweenCards(super._screen, super._focalLength) : super._();

  @override
  StationPlacement get stationPlacement => StationPlacement.betweenCards;

  @override
  ScreenPoint _bodyPoint(int section, ReadingScreenGeometry page) =>
      ScreenPoint.onPage(
        x: 0.5 + _bodyPixelsFromMiddle.x / _screen.width,
        scrollOffsetAtTop:
            page.gapMiddleAbove(section) + _bodyPixelsFromMiddle.y,
        screenHeight: _screen.height,
      );

  @override
  ScreenPoint _holePoint(int section, ReadingScreenGeometry page) =>
      ScreenPoint.onPage(
        x: 0.5,
        scrollOffsetAtTop: page.gapMiddleAbove(section),
        screenHeight: _screen.height,
      );
}
