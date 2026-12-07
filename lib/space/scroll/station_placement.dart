import 'dart:math' as math;

import '../range.dart';
import 'section_span.dart';

/// Where each section layout puts the page's stations: the scroll offsets
/// where the page shows each one. The Landing's station is first, then one
/// station for each section.
sealed class StationPlacement {
  const StationPlacement();

  /// The sections are in a reading panel, and the scene shows right of it.
  static const besidePanel = _BesidePanel();

  /// The sections are cards across the view, and each body shows in the
  /// gap above its card.
  static const betweenCards = _BetweenCards();

  /// The scroll offsets of each station, in page order. The first station's
  /// offsets start at 0, each next station's start where the ones before
  /// them end, and the last station's end at [maxScroll].
  List<Range> scrollOffsetsOf(
    List<SectionSpan> sections, {
    required double viewHeight,
    required double maxScroll,
  }) {
    assert(sections.isNotEmpty, 'The page has no sections.');
    assert(viewHeight > 0, 'The view height is $viewHeight.');
    assert(maxScroll > 0, 'The page does not scroll.');
    final firstArrival =
        sections.first.topAppearsAt(viewHeight) +
        _firstSectionTopAtArrival * viewHeight;
    final landingEnd = _landingEndFraction * math.max(0.0, firstArrival);
    final stationStarts = [0.0, landingEnd];
    for (var index = 1; index < sections.length; index++) {
      final boundary = _boundaryBetween(
        sections[index - 1],
        sections[index],
        viewHeight: viewHeight,
      );
      stationStarts.add(math.max(stationStarts.last, boundary));
    }
    final fittedStarts = _fittedToPage(stationStarts, maxScroll);
    return List.unmodifiable([
      for (final (index, start) in fittedStarts.indexed)
        Range(
          start,
          index + 1 < fittedStarts.length ? fittedStarts[index + 1] : maxScroll,
        ),
    ]);
  }

  /// Where the first section's top is in the view when the page reaches
  /// its station: 0 at the view's bottom, 1 at its top.
  double get _firstSectionTopAtArrival;

  /// The scroll offset at which the page changes from [above]'s station to
  /// [below]'s.
  double _boundaryBetween(
    SectionSpan above,
    SectionSpan below, {
    required double viewHeight,
  });
}

final class _BesidePanel extends StationPlacement {
  const _BesidePanel();

  /// Where a section's top is in the view when the page reaches its
  /// station: 0 at the view's bottom, 1 at its top.
  static const _sectionTopAtArrival = 0.75;

  @override
  double get _firstSectionTopAtArrival => _sectionTopAtArrival;

  /// Halfway from where [above] leaves the view to where [below] arrives.
  @override
  double _boundaryBetween(
    SectionSpan above,
    SectionSpan below, {
    required double viewHeight,
  }) {
    // A section shorter than the view stays until it reaches the view's top.
    final departure = math.max(above.bottomAppearsAt(viewHeight), above.top);
    final arrival =
        below.topAppearsAt(viewHeight) + _sectionTopAtArrival * viewHeight;
    return (departure + arrival) / 2;
  }
}

final class _BetweenCards extends StationPlacement {
  const _BetweenCards();

  @override
  double get _firstSectionTopAtArrival => 0.38;

  /// Where [above]'s middle is at the view's middle.
  @override
  double _boundaryBetween(
    SectionSpan above,
    SectionSpan below, {
    required double viewHeight,
  }) {
    final aboveMiddle = (above.top + above.bottom) / 2;
    return aboveMiddle - viewHeight / 2;
  }
}

/// On a short page, some stations start at or past [maxScroll]. Those
/// stations and the one before them share the scroll from that one's start to
/// [maxScroll] equally.
List<double> _fittedToPage(List<double> stationStarts, double maxScroll) {
  final firstPastEnd = stationStarts.indexWhere((start) => start >= maxScroll);
  if (firstPastEnd == -1) return stationStarts;
  final sharedStart = stationStarts[firstPastEnd - 1];
  final sharedCount = stationStarts.length - firstPastEnd + 1;
  final scrollPerStation = (maxScroll - sharedStart) / sharedCount;
  return [
    ...stationStarts.take(firstPastEnd),
    for (var index = 1; index < sharedCount; index++)
      sharedStart + index * scrollPerStation,
  ];
}

extension on SectionSpan {
  /// The scroll offset at which the section's top shows at the view's bottom.
  double topAppearsAt(double viewHeight) => top - viewHeight;

  /// The scroll offset at which the section's bottom shows at the view's
  /// bottom.
  double bottomAppearsAt(double viewHeight) => bottom - viewHeight;
}

/// How far the page scrolls from the top to the first section's arrival,
/// from 0 to 1, before the view leaves the Landing.
const _landingEndFraction = 0.2;
