import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/square_reveal.dart';

void main() {
  // Two letters of a 3 by 2 grid, with a column between them.
  const columns = 7;
  const rows = 2;
  const squares = <Cell>[
    (column: 0, row: 0),
    (column: 2, row: 0),
    (column: 1, row: 1),
    (column: 4, row: 0),
    (column: 5, row: 1),
    (column: 6, row: 1),
  ];

  List<RevealedSquare> squaresAt(
    SquareReveal reveal,
    double progress, {
    required bool isFromRight,
  }) => reveal.squaresAt(
    progress,
    squares: squares,
    columns: columns,
    rows: rows,
    groupColumns: 4,
    isFromRight: isFromRight,
  );

  for (final reveal in SquareReveal.values) {
    for (final isFromRight in [false, true]) {
      final side = isFromRight ? 'right' : 'left';

      test('$reveal from the $side shows nothing at the start', () {
        expect(squaresAt(reveal, 0, isFromRight: isFromRight), isEmpty);
      });

      test('$reveal from the $side ends with each square, settled', () {
        expect(
          squaresAt(reveal, 1, isFromRight: isFromRight),
          unorderedEquals([
            for (final cell in squares)
              (cell: cell, size: 1, kind: RevealedSquareKind.settled),
          ]),
        );
      });

      test('$reveal from the $side keeps its squares in the grid', () {
        for (var step = 1; step < 100; step++) {
          for (final square in squaresAt(
            reveal,
            step / 100,
            isFromRight: isFromRight,
          )) {
            final column = square.cell.column;
            // A mosaic's last block can reach past the far side.
            if (reveal != .mosaic) {
              expect(column, inInclusiveRange(0, columns - 1));
            }
            // A scan's beam reaches a row past the grid.
            if (square.kind == .beam) {
              expect(square.cell.row, inInclusiveRange(-1, rows));
            } else {
              expect(square.cell.row, inInclusiveRange(0, rows - 1));
            }
          }
        }
      });
    }
  }

  for (final reveal in [
    SquareReveal.dither,
    SquareReveal.typewriter,
    SquareReveal.scan,
  ]) {
    test('$reveal keeps each square that it shows', () {
      var shown = <Cell>{};
      for (var step = 0; step <= 100; step++) {
        final now = {
          for (final square in squaresAt(reveal, step / 100, isFromRight: true))
            if (square.kind != .beam) square.cell,
        };
        expect(now.containsAll(shown), isTrue, reason: 'at ${step / 100}');
        shown = now;
      }
    });
  }

  test('a scan shows the squares near the start side first', () {
    final half = squaresAt(.scan, 0.5, isFromRight: true);
    expect(
      half.map((square) => square.cell.column),
      everyElement(greaterThanOrEqualTo(columns ~/ 2 - 1)),
    );
  });

  test('the line under the grid ends no later than the squares', () {
    for (final reveal in SquareReveal.values) {
      expect(reveal.lineFractionAt(0), 0);
      expect(reveal.lineFractionAt(1), 1);
    }
  });
}
