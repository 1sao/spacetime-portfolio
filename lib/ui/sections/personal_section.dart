import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../demos/website/site_screenshot.dart';
import '../../demos/website/website_demo.dart';
import '../reading/app_demo/placeholder_demo.dart';
import '../reading/body_text.dart';
import '../reading/entry.dart';
import '../reading/question_row.dart';
import '../reading/section_frame.dart';
import '../reading/section_heading.dart';
import '../spacing.dart';

class PersonalSection extends ConsumerWidget {
  const PersonalSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SectionFrame(
    heading: const SectionHeading(.personal),
    spacing: SiteSpacing.entryGap,
    children: [
      Entry(
        title: 'This website',
        details: '[Year] · [Stack]',
        demo: ref.watch(siteScreenshotProvider.select((it) => it.hasError))
            ? null
            : const WebsiteDemo(),
        children: const [
          QuestionRow(
            '[Question]',
            isOnlyBesideAnswer: true,
            answer: BodyText(
              '[Why I made it, and the idea that it started from. One '
              'sentence on what the reader sees behind this text, and what '
              'draws it.]',
            ),
          ),
          QuestionRow(
            '[Question]',
            answer: BodyText(
              '[Why I chose these tools: what I already knew, what I wanted '
              'to try, and how it compares with the usual choice for a '
              'website. One sentence on what was new for me.]',
            ),
          ),
          QuestionRow(
            '[Question]',
            answer: BodyText(
              '[How true to life the scene is. Which parts follow the real '
              'physics, which parts only look right, and where I started '
              'from. Then why I went further than a page like this needs.]',
            ),
          ),
          QuestionRow(
            '[Question]',
            answer: BodyText(
              '[The hardest part, in a few sentences: what the tools could '
              'not do on the web, what I fixed myself, and what still does '
              'not work. One sentence on how I would start this project '
              'today.]',
            ),
          ),
        ],
      ),
      const Entry(
        title: '[Project two]',
        details: '[Year] · [Stack]',
        demo: PlaceholderDemo(device: .phone, note: '[App demo]'),
        children: [BodyText('[Why I made it and what I learned.]')],
      ),
    ],
  );
}
