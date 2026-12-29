import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../demos/website/site_screenshot.dart';
import '../../demos/website/website_demo.dart';
import '../reading/app_demo/placeholder_demo.dart';
import '../reading/body_text.dart';
import '../reading/entry.dart';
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
        children: const [BodyText('[Why I made it and what I learned.]')],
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
