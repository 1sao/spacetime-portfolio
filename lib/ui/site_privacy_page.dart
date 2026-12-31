import 'package:material_ui/material_ui.dart';

import '../content/site_content.dart';
import 'colors.dart';
import 'line_break_selection.dart';
import 'reading/heading.dart';
import 'reading/link_span.dart';
import 'site_page.dart';
import 'spacing.dart';
import 'tab_skipped_selection_area.dart';
import 'type.dart';

/// What the site collects about a visit, and where it goes.
class SitePrivacyPage extends StatelessWidget {
  const SitePrivacyPage({super.key});

  /// Relative to [SitePage.path], because the route is under it.
  static const path = 'privacy';
  static final uri = Uri(path: '${SitePage.path}$path');

  static const _collectedData = [
    (
      label: 'Visits (Umami, EU): ',
      details:
          'which sections you view and for how long, links you open, and how '
          'you use the device demos and the star system. Also your browser, '
          'OS, device type, country and the site that sent you. No IP address '
          'or other personal data is kept. Data is kept for 6 months.',
    ),
    (
      label: 'Errors (Sentry, EU): ',
      details:
          'if the site breaks, a report with the error, your browser, OS and '
          'the page address. No IP address is kept. Reports are deleted after '
          '30 days.',
    ),
    (
      label: 'Hosting (Vercel): ',
      details: 'like any web server, Vercel logs your IP address for security.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final labelStyle = type.body.copyWith(
      color: SiteColors.lampWhite,
      fontWeight: .w600,
    );
    return Scaffold(
      // Make the title a heading, so that a screen reader can jump to the
      // page's start.
      appBar: AppBar(title: const Heading('Privacy', level: 1)),
      body: TabSkippedSelectionArea(
        child: SingleChildScrollView(
          padding: const .all(SiteSpacing.gutter),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SiteSpacing.bodyTextMaxWidth,
              ),
              child: DefaultTextStyle(
                style: type.body,
                child: LineBreakSelection(
                  child: Column(
                    crossAxisAlignment: .start,
                    spacing: SiteSpacing.paragraph,
                    children: [
                      const Text(
                        'This site sets no cookies and stores nothing on your '
                        "device. It doesn't know who you are.",
                      ),
                      for (final (:label, :details) in _collectedData)
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: label, style: labelStyle),
                              TextSpan(text: details),
                            ],
                          ),
                        ),
                      const Text(
                        'Nothing is sold or used for ads. I use this only to '
                        'see what works and fix what breaks (legitimate '
                        'interest, GDPR Art. 6(1)(f)).',
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Questions: '),
                            LinkSpan(contactEmail.path, uri: contactEmail),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
