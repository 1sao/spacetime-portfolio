import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/placeholder_demo.dart';
import 'package:spacetime_portfolio/ui/reading/body_text.dart';
import 'package:spacetime_portfolio/ui/reading/entry.dart';
import 'package:spacetime_portfolio/ui/reading/question_row.dart';
import 'package:spacetime_portfolio/ui/theme.dart';

void main() {
  testWidgets('an answer beside its question is as wide as the text beside a '
      'phone demo', (tester) async {
    final longText = 'word ' * 100;
    await _pump(tester, [
      Entry(
        title: 'Title',
        details: 'Details',
        demo: const PlaceholderDemo(device: .phone, note: 'Note'),
        children: [BodyText(longText, key: const Key('beside a phone'))],
      ),
      QuestionRow(
        'Question',
        answer: BodyText(longText, key: const Key('answer')),
      ),
    ]);

    expect(
      tester.getSize(find.byKey(const Key('answer'))).width,
      tester.getSize(find.byKey(const Key('beside a phone'))).width,
    );
  });

  testWidgets('a screen reader reads each answer right after its question', (
    tester,
  ) async {
    await _pump(tester, [
      for (final i in [1, 2])
        QuestionRow('Question $i', answer: BodyText('Answer $i. ' * 50)),
    ]);

    expect(
      tester.semantics.simulatedAccessibilityTraversal().map(
        (node) => node.label,
      ),
      [
        'Question 1',
        startsWith('Answer 1.'),
        'Question 2',
        startsWith('Answer 2.'),
      ],
    );
  });

  testWidgets('a question that is only beside its answer is left out where the '
      'answer has no space beside it', (tester) async {
    const row = QuestionRow(
      'Question',
      isOnlyBesideAnswer: true,
      answer: BodyText('Answer'),
    );

    await _pump(tester, [row], windowWidth: 1440);
    expect(find.text('Question'), findsOne);

    await _pump(tester, [row], windowWidth: 800);
    expect(find.text('Question'), findsNothing);
    expect(find.text('Answer'), findsOne);
  });
}

Future<void> _pump(
  WidgetTester tester,
  List<Widget> children, {
  double windowWidth = 1440,
}) async {
  tester.view
    ..physicalSize = Size(windowWidth, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: siteTheme(.large),
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 800, child: Column(children: children)),
          ),
        ),
      ),
    ),
  );
}
