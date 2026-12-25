import 'package:material_ui/material_ui.dart';

import '../../demos/loyalty/loyalty_demo.dart';
import '../../demos/screen_time/screen_time_demo.dart';
import '../../demos/truck_tablet/truck_tablet_demo.dart';
import '../reading/app_demo/placeholder_demo.dart';
import '../reading/body_text.dart';
import '../reading/entry.dart';
import '../reading/section_frame.dart';
import '../reading/section_heading.dart';
import '../spacing.dart';

class WorkSection extends StatelessWidget {
  const WorkSection({super.key});

  @override
  Widget build(BuildContext context) => const SectionFrame(
    heading: SectionHeading(.work),
    spacing: SiteSpacing.entryGap,
    children: [
      Entry(
        title: 'White-label loyalty apps',
        details: '[Client] · [Years] · [Platforms]',
        demo: LoyaltyDemo(),
        children: [
          BodyText(
            '[What the client needed, what the team built, and my part '
            'in it.]',
          ),
          BodyText('[One result that a number or a store rating shows.]'),
        ],
      ),
      Entry(
        title: 'Truck tablets',
        details: '[Client] · [Years] · [Platforms]',
        demo: TruckTabletDemo(),
        children: [
          BodyText('[The problem in the cab, and how the app solved it.]'),
          BodyText('[My part: the parts of the app I designed or built.]'),
        ],
      ),
      Entry(
        title: 'Speech trainer',
        details: '[Client] · [Years] · [Platforms]',
        demo: PlaceholderDemo(device: .phone, note: '[App demo]'),
        children: [
          BodyText('[Who uses it and what it trains.]'),
          BodyText('[The hardest technical part, in one or two sentences.]'),
        ],
      ),
      Entry(
        title: 'Parental control',
        details: '[Years] · [Platforms]',
        demo: ScreenTimeDemo(),
        children: [
          BodyText('[What the app does for parents, and my part in it.]'),
          BodyText('[One result that a number or a store rating shows.]'),
        ],
      ),
    ],
  );
}
