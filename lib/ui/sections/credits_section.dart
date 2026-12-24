import 'package:material_ui/material_ui.dart';

import '../../content/site_content.dart';
import '../colors.dart';
import '../reading/section_frame.dart';
import '../reading/section_heading.dart';
import '../reading/text_link.dart';
import '../site_license_page.dart';
import '../site_privacy_page.dart';
import '../spacing.dart';
import '../type.dart';

class CreditsSection extends StatelessWidget {
  const CreditsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final workStyle = context.type.body.copyWith(
      color: SiteColors.lampWhite,
      fontWeight: FontWeight.w600,
    );
    return SectionFrame(
      heading: const SectionHeading(.credits),
      spacing: SiteSpacing.sm,
      children: [
        for (final credit in credits)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(credit.workName, style: workStyle),
              Text(
                '${credit.usage} · ${credit.author} · ${credit.licenseName}',
                style: context.type.entryDetails,
              ),
            ],
          ),
        Wrap(
          spacing: SiteSpacing.entryGap / 2,
          runSpacing: SiteSpacing.xs,
          children: [
            TextLink('All licenses', uri: SiteLicensePage.uri),
            TextLink('Privacy', uri: SitePrivacyPage.uri),
          ],
        ),
      ],
    );
  }
}
