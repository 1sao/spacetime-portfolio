import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/playground/text_lines.dart';

void main() {
  testWidgets('the space under a long line is free where the next line is '
      'shorter', (tester) async {
    await tester.pumpWidget(
      const Align(
        alignment: .topLeft,
        child: Text(
          'A long line\nShort',
          textDirection: .ltr,
          style: TextStyle(fontSize: 20, height: 2),
        ),
      ),
    );
    final text = tester.renderObject(find.byType(Text));
    final lines = text.textLinesIn(text);
    bool isCovered(Offset point) => lines.any((it) => it.contains(point));

    // Each line is 40 px high, and its letters are in the middle of it.
    expect(isCovered(const Offset(50, 20)), isTrue);
    expect(isCovered(const Offset(50, 40)), isTrue);
    expect(isCovered(const Offset(150, 20)), isTrue);
    expect(isCovered(const Offset(150, 40)), isFalse);
  });
}
