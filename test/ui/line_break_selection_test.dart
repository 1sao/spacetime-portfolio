import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/content/site_content.dart';
import 'package:spacetime_portfolio/ui/line_break_selection.dart';
import 'package:spacetime_portfolio/ui/reading/body_text.dart';
import 'package:spacetime_portfolio/ui/reading/link_span.dart';
import 'package:spacetime_portfolio/ui/site_privacy_page.dart';
import 'package:spacetime_portfolio/ui/theme.dart';

void main() {
  testWidgets('copied texts are on separate lines, and a link stays in its '
      'paragraph', (tester) async {
    String? selectedText;
    await tester.pumpWidget(
      MaterialApp(
        theme: siteTheme(.large),
        home: SelectionArea(
          onSelectionChanged: (content) => selectedText = content?.plainText,
          child: SingleChildScrollView(
            child: LineBreakSelection(
              child: Column(
                children: [
                  const Text('Question?'),
                  BodyText.rich([
                    const TextSpan(text: 'See '),
                    LinkSpan(
                      'the link',
                      uri: Uri.parse('https://example.com'),
                      punctuation: ',',
                    ),
                    const TextSpan(text: ' then go on.'),
                  ]),
                  const Text('End'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll(SelectionChangedCause.keyboard);
    await tester.pump();

    expect(selectedText, 'Question?\nSee the link, then go on.\nEnd');
  });

  testWidgets('the privacy page copies each paragraph on its own line', (
    tester,
  ) async {
    String? copiedText;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      MaterialApp(theme: siteTheme(.large), home: const SitePrivacyPage()),
    );
    await tester.pumpAndSettle();
    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll(SelectionChangedCause.keyboard);
    await tester.pump();

    Actions.invoke(
      tester.element(find.text(contactEmail.path)),
      CopySelectionTextIntent.copy,
    );
    await tester.pump();

    expect(copiedText, endsWith('\nQuestions: ${contactEmail.path}'));
  });
}
