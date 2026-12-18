/// A cell of a grid of squares, counted from the grid's top left.
typedef Cell = ({int column, int row});

/// A square that a [SquareReveal] shows: [size] cells wide and high, with its
/// top left at [cell].
typedef RevealedSquare = ({Cell cell, int size, RevealedSquareKind kind});

enum RevealedSquareKind {
  /// One of the grid's squares, in its final look.
  settled,

  /// One of the grid's squares, at the front of the reveal.
  leading,

  /// An empty cell at the front of the reveal.
  beam,
}

/// A way to show the squares of a grid a few at a time, from its start side
/// to its other side.
enum SquareReveal {
  /// In an ordered dither that moves from the start side.
  dither,

  /// One group of columns at a time from the start side, each row by row.
  typewriter,

  /// As blocks of 4 cells, then 2, then the squares themselves, from the start
  /// side.
  mosaic,

  /// Behind a bright beam two columns wide that moves from the start side. The
  /// beam is a row taller than the grid at the top and at the bottom.
  scan;

  /// The squares to draw at [progress], from 0 (none) to 1 (each of [squares]
  /// as [RevealedSquareKind.settled], at size 1).
  ///
  /// [squares] are in a grid of [columns] and [rows]. [groupColumns] is the
  /// width of a [typewriter] group, such as a letter and its space. The start
  /// side is the right side if [isFromRight], else the left side.
  List<RevealedSquare> squaresAt(
    double progress, {
    required List<Cell> squares,
    required int columns,
    required int rows,
    required int groupColumns,
    required bool isFromRight,
  }) {
    if (progress <= 0) return const [];
    // Columns from the start side, so that each pattern has one direction.
    final grid = _StartGrid(columns, isFromRight: isFromRight);
    final fromStart = [for (final cell in squares) grid.flip(cell)];
    final List<RevealedSquare> shown;
    if (progress >= 1) {
      shown = [
        for (final cell in fromStart)
          (cell: cell, size: 1, kind: RevealedSquareKind.settled),
      ];
    } else {
      shown = switch (this) {
        dither => _ditherAt(progress, fromStart, columns),
        typewriter => _typewriterAt(progress, fromStart, groupColumns),
        mosaic => _mosaicAt(progress, fromStart, columns),
        scan => _scanAt(progress, fromStart, columns, rows),
      };
    }
    return [
      for (final square in shown)
        (
          cell: grid.flip(square.cell, width: square.size),
          size: square.size,
          kind: square.kind,
        ),
    ];
  }

  /// How much of the line under the grid shows at [progress], from 0 to 1.
  double lineFractionAt(double progress) =>
      (progress / _lineEnd).clamp(0.0, 1.0);

  // The beam draws the line as it goes, so the line keeps up with it. The
  // other patterns draw the line first, as the leader would go on.
  double get _lineEnd => this == scan ? 0.9 : 0.35;

  static List<RevealedSquare> _ditherAt(
    double progress,
    List<Cell> squares,
    int columns,
  ) {
    final lastColumn = columns > 1 ? columns - 1 : 1;
    return [
      for (final cell in squares)
        if (progress >=
            _ditherTravel * cell.column / lastColumn +
                (1 - _ditherTravel) *
                    (_bayer[cell.row % 4][cell.column % 4] + 0.5) /
                    16)
          (cell: cell, size: 1, kind: RevealedSquareKind.settled),
    ];
  }

  static List<RevealedSquare> _typewriterAt(
    double progress,
    List<Cell> squares,
    int groupColumns,
  ) {
    int groupOf(Cell cell) => cell.column ~/ groupColumns;
    final ordered = [...squares]
      ..sort(
        (a, b) => switch (groupOf(a).compareTo(groupOf(b))) {
          0 => switch (a.row.compareTo(b.row)) {
            0 => a.column.compareTo(b.column),
            final byRow => byRow,
          },
          final byGroup => byGroup,
        },
      );
    final shownCount = (progress * ordered.length).floor();
    if (shownCount == 0) return const [];
    final typingGroup = shownCount < ordered.length
        ? groupOf(ordered[shownCount])
        : -1;
    return [
      for (final cell in ordered.take(shownCount))
        (
          cell: cell,
          size: 1,
          kind: groupOf(cell) == typingGroup
              ? RevealedSquareKind.leading
              : RevealedSquareKind.settled,
        ),
    ];
  }

  static List<RevealedSquare> _mosaicAt(
    double progress,
    List<Cell> squares,
    int columns,
  ) {
    final filled = squares.toSet();
    final lastColumn = columns > 1 ? columns - 1 : 1;
    final squaresByBlock = <Cell, List<Cell>>{};
    for (final cell in squares) {
      final block = (
        column: cell.column ~/ _largestBlock * _largestBlock,
        row: cell.row ~/ _largestBlock * _largestBlock,
      );
      (squaresByBlock[block] ??= []).add(cell);
    }
    return [
      for (final MapEntry(key: block, value: blockSquares)
          in squaresByBlock.entries)
        ..._mosaicBlockAt(
          // The blocks near the start side get sharp first.
          progress - _mosaicTravel * block.column / lastColumn,
          block,
          blockSquares,
          filled,
        ),
    ];
  }

  static List<RevealedSquare> _mosaicBlockAt(
    double blockProgress,
    Cell block,
    List<Cell> blockSquares,
    Set<Cell> filled,
  ) {
    final stage = (blockProgress / (1 - _mosaicTravel) * 4).floor();
    if (stage <= 0) return const [];
    if (stage >= 3) {
      return [
        for (final cell in blockSquares)
          (cell: cell, size: 1, kind: RevealedSquareKind.settled),
      ];
    }
    final size = stage == 1 ? _largestBlock : _largestBlock ~/ 2;
    final minFilled = stage == 1 ? 4 : 2;
    return [
      for (var row = block.row; row < block.row + _largestBlock; row += size)
        for (
          var column = block.column;
          column < block.column + _largestBlock;
          column += size
        )
          if (filled.countIn((column: column, row: row), size) >= minFilled)
            (
              cell: (column: column, row: row),
              size: size,
              kind: RevealedSquareKind.settled,
            ),
    ];
  }

  static List<RevealedSquare> _scanAt(
    double progress,
    List<Cell> squares,
    int columns,
    int rows,
  ) {
    // The beam starts out of the grid and ends past it, so that each column
    // has its time in the beam.
    final beamEnd = progress * (columns + _beamColumns);
    bool isInBeam(int column) =>
        column < beamEnd && column >= beamEnd - _beamColumns;
    final filled = squares.toSet();
    return [
      for (var column = 0; column < columns; column++)
        if (isInBeam(column))
          // A row past the grid on each side, so the beam reads as a bar.
          for (var row = -1; row <= rows; row++)
            if (!filled.contains((column: column, row: row)))
              (
                cell: (column: column, row: row),
                size: 1,
                kind: RevealedSquareKind.beam,
              ),
      for (final cell in squares)
        if (cell.column < beamEnd)
          (
            cell: cell,
            size: 1,
            kind: isInBeam(cell.column)
                ? RevealedSquareKind.leading
                : RevealedSquareKind.settled,
          ),
    ];
  }

  /// How much of a [dither]'s threshold comes from the distance to the start
  /// side, and not from the dither.
  static const _ditherTravel = 0.5;

  /// How much later the last column of a [mosaic] starts than the first, as a
  /// part of the whole reveal.
  static const _mosaicTravel = 0.35;

  static const _largestBlock = 4;
  static const _beamColumns = 2;

  static const _bayer = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
  ];
}

extension on Set<Cell> {
  /// The cells of this set in the square [size] cells wide at [topLeft].
  int countIn(Cell topLeft, int size) => [
    for (var row = topLeft.row; row < topLeft.row + size; row++)
      for (
        var column = topLeft.column;
        column < topLeft.column + size;
        column++
      )
        if (contains((column: column, row: row))) true,
  ].length;
}

/// Turns the columns of a grid so that they count from its start side.
class _StartGrid {
  const _StartGrid(this.columns, {required this.isFromRight});

  final int columns;
  final bool isFromRight;

  /// Moves a square [width] cells wide at [cell] to the other count of
  /// columns. It goes both ways.
  Cell flip(Cell cell, {int width = 1}) => isFromRight
      ? (column: columns - cell.column - width, row: cell.row)
      : cell;
}
