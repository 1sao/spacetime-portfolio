import 'dart:math' as math;

import 'package:flutter/rendering.dart';

extension TextLines on RenderObject {
  /// Rectangles that cover the text in this render object, in the coordinates
  /// of [ancestor].
  ///
  /// For example, a paragraph of two lines gives three: one for each line, and
  /// one for the space between them, as wide as the shorter line.
  List<Rect> textLinesIn(RenderObject ancestor) {
    final lines = <Rect>[];
    void visit(RenderObject object) {
      if (object is RenderParagraph) {
        final position = object.localToGlobal(.zero, ancestor: ancestor);
        lines.addAll(object._lines.map((line) => line.shift(position)));
      }
      object.visitChildren(visit);
    }

    visit(this);
    return lines;
  }
}

extension on RenderParagraph {
  List<Rect> get _lines {
    // Each line is one box, because the text has one style.
    final boxes = getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.toPlainText().length),
      boxHeightStyle: .max,
    );
    final TextStyle(:fontSize!, :height!) = text.style!;
    // Trim each line to its letters, because its box is much higher. In the
    // site's fonts, capitals are 2/3 of the font size high, about in the middle.
    final spaceAroundLetters =
        textScaler.scale(fontSize) * (height - 2 / 3) / 2;
    final lines = [
      for (final box in boxes)
        Rect.fromLTRB(
          box.left,
          box.top + spaceAroundLetters,
          box.right,
          box.bottom - spaceAroundLetters,
        ),
    ];
    return [
      ...lines,
      for (final (index, below) in lines.skip(1).indexed)
        .fromLTRB(
          below.left,
          lines[index].bottom,
          math.min(lines[index].right, below.right),
          below.top,
        ),
    ];
  }
}
