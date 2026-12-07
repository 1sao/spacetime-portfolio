import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/section_span.dart';
import 'package:spacetime_portfolio/space/scroll/station_placement.dart';

import '../../matchers.dart';
import 'scripts.dart';

void main() {
  const viewHeight = 800.0;

  final tallAndShortSections = sectionsBetween([
    700,
    1100,
    3800,
    4200,
    6000,
    9400,
  ]);
  const tallAndShortSectionsMaxScroll = 8600.0;

  final layouts = {
    'tall and short sections': (
      sections: tallAndShortSections,
      maxScroll: tallAndShortSectionsMaxScroll,
    ),
    'short first section': (
      sections: sectionsBetween([700, 820, 2600, 3800, 5000, 6400]),
      maxScroll: 5600.0,
    ),
    'boundaries a few pixels apart': (
      sections: sectionsBetween([700, 1500, 1510, 1520, 2400, 3600]),
      maxScroll: 2800.0,
    ),
    "a page that ends where a station's scroll offsets end": (
      sections: sectionsBetween([700, 1500, 2300, 3100, 3900, 4700]),
      maxScroll: 1500.0,
    ),
    'a view taller than most sections': (
      sections: sectionsBetween([1800, 2300, 2900, 3400, 3900, 4300]),
      maxScroll: 1700.0,
    ),
  };

  for (final (layoutName, placement) in [
    ('panel', StationPlacement.besidePanel),
    ('cards', StationPlacement.betweenCards),
  ]) {
    for (final MapEntry(key: name, value: layout) in layouts.entries) {
      test("$layoutName, $name: the stations' scroll offsets cover the page "
          'from its top to its end, each starting where the ones before them '
          'end, and each section gets some scroll', () {
        final ranges = placement.scrollOffsetsOf(
          layout.sections,
          viewHeight: viewHeight,
          maxScroll: layout.maxScroll,
        );
        expect(ranges, hasLength(layout.sections.length + 1));
        expect(ranges.first.start, 0);
        expect(ranges.last.end, layout.maxScroll);
        for (var station = 0; station + 1 < ranges.length; station++) {
          expect(
            ranges[station + 1].start,
            ranges[station].end,
            reason: 'after station $station',
          );
        }
        for (final (index, range) in ranges.skip(1).indexed) {
          expect(range.length, greaterThan(0), reason: 'section $index');
        }
      });
    }
  }

  group('beside the panel', () {
    final ranges = StationPlacement.besidePanel.scrollOffsetsOf(
      tallAndShortSections,
      viewHeight: viewHeight,
      maxScroll: tallAndShortSectionsMaxScroll,
    );

    test("each section's station shows when the section's top reaches the "
        'top of the view, and a little above it', () {
      for (final (section, span) in tallAndShortSections.indexed) {
        final range = ranges[section + 1];
        for (final offset in [span.top - 40, span.top]) {
          expect(
            offset,
            inInclusiveRange(range.start, range.end),
            reason: 'section $section at $offset',
          );
        }
      }
    });

    test("each section's station shows at least until the section's bottom "
        'reaches the bottom of the view', () {
      for (final (section, span) in tallAndShortSections.indexed) {
        expect(
          ranges[section + 1].end,
          greaterThanOrEqualTo(span.bottom - viewHeight),
          reason: 'section $section',
        );
      }
    });
  });

  group('between the cards', () {
    // A tall card, a short one, then two tall ones, with gaps between them.
    const cards = [
      SectionSpan(top: 700, bottom: 1900),
      SectionSpan(top: 2140, bottom: 2440),
      SectionSpan(top: 2680, bottom: 4180),
      SectionSpan(top: 4420, bottom: 5420),
    ];
    final ranges = StationPlacement.betweenCards.scrollOffsetsOf(
      cards,
      viewHeight: viewHeight,
      maxScroll: 4650,
    );
    Iterable<double> offsetsIn(double start, double end) sync* {
      for (var offset = start; offset <= end; offset += 10) {
        yield offset;
      }
    }

    test('the station changes while a card that is not the last fills the '
        'view', () {
      for (final (card, span) in cards.take(cards.length - 1).indexed) {
        final fillsViewFrom = span.top;
        final fillsViewTo = span.bottom - viewHeight;
        if (fillsViewTo < fillsViewFrom) continue;
        final cardBelowStart = ranges[card + 2].start;
        expect(
          cardBelowStart,
          inInclusiveRange(fillsViewFrom, fillsViewTo),
          reason: 'card $card',
        );
      }
    });

    test("a card's station shows while the gap above the card is the only "
        'gap in the view', () {
      for (var card = 1; card < cards.length; card++) {
        final cardAbove = cards[card - 1];
        final gapAboveCardAboveLeavesAt = cardAbove.top;
        final gapAppearsAt = cardAbove.bottom - viewHeight;
        final gapLeavesAt = cards[card].top;
        final gapBelowAppearsAt = cards[card].bottom - viewHeight;
        final range = ranges[card + 1];
        for (final offset in offsetsIn(
          math.max(gapAppearsAt, gapAboveCardAboveLeavesAt),
          math.min(gapLeavesAt, gapBelowAppearsAt),
        )) {
          expect(
            offset,
            inInclusiveRange(range.start, range.end),
            reason: 'card $card at $offset',
          );
        }
      }
    });

    test('around a short card, the station changes when the card is in the '
        'middle of the view', () {
      final shortCard = cards[1];
      final cardMiddle = (shortCard.top + shortCard.bottom) / 2;
      final cardInViewMiddleAt = cardMiddle - viewHeight / 2;
      expect(ranges[3].start, nearlyEquals(cardInViewMiddleAt));
    });
  });
}
