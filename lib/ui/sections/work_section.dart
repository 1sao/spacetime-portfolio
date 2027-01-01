import 'package:material_ui/material_ui.dart';

import '../../demos/loyalty/loyalty_demo.dart';
import '../../demos/screen_time/screen_time_demo.dart';
import '../../demos/speech/speech_demo.dart';
import '../../demos/truck_tablet/truck_tablet_demo.dart';
import '../reading/body_text.dart';
import '../reading/entry.dart';
import '../reading/link_span.dart';
import '../reading/question_list.dart';
import '../reading/question_row.dart';
import '../reading/section_frame.dart';
import '../reading/section_heading.dart';
import '../reading/text_link.dart';
import '../spacing.dart';

class WorkSection extends StatelessWidget {
  const WorkSection({super.key});

  @override
  Widget build(BuildContext context) => SectionFrame(
    heading: const SectionHeading(.work),
    spacing: SiteSpacing.entryGap,
    children: [
      Entry(
        title: 'White-label loyalty apps',
        details: 'Lobyco · 2025–2026 · Android',
        demo: const LoyaltyDemo(),
        children: [
          const BodyText(
            'A quarter of Danish households use Coop’s app, one of the '
            'white-label apps we built at Lobyco. I owned Offer Universe, the '
            'feature most shoppers open the app for, from design to release. '
            'It was the app’s first feature with optimistic updates, and it’s '
            'fully accessible. I also redesigned Coop’s payment and consent '
            'flows. Thanks to a joint effort by my team, the app’s store '
            'rating climbed from 4 stars to 4.8.',
          ),
          const BodyText(
            'Coop aside, I built features for all our clients, such as '
            'server-configurable app UI and haptic feedback for key '
            'interactions. I also led upgrades of the build tools and core '
            'libraries behind more than 16 apps and services, and helped '
            'launch an app for a new brand.',
          ),
          const BodyText(
            'I was one of the first on the team to try Claude Code. I shared '
            'what worked in our weekly meetings, then gave the whole mobile '
            'team the final push to switch with a live demo.',
          ),
          TextLink(
            'Coop on Google Play',
            uri: Uri.parse(
              'https://play.google.com/store/apps/details?id=dk.coop.coopplus',
            ),
          ),
          const QuestionList(
            questions: [
              Question(
                'What made Offer Universe challenging to build?',
                answer: BodyText(
                  'Keeping the scroll position steady and the section tabs in '
                  'sync with the list. What’s on the screen can change at any '
                  'moment, either because the user switches store chains or '
                  'because we update the offers. Through all of that, the '
                  'scroll must stay consistent. No public library did this '
                  'well enough, so I built my own solution.',
                ),
              ),
              Question(
                'What did you show in the Claude Code demo?',
                answer: BodyText(
                  'Mostly how hands-off it can be. With the right sandbox, '
                  'MCP servers, and skills, you can launch ten agents or '
                  'more, each on its own work, while you plan, supervise, and '
                  'verify the results. And that the command line isn’t scary.',
                ),
              ),
            ],
          ),
        ],
      ),
      const Entry(
        title: 'Truck tablets',
        details: 'Volpis · 2022–2024 · Android',
        demo: TruckTabletDemo(),
        children: [
          QuestionRow(
            'What did you build?',
            isOnlyBesideAnswer: true,
            answer: BodyText(
              'I redesigned the tablets’ system apps: the launcher, settings, '
              'onboarding, and backup and restore. I also added cloud '
              'backups, where drivers had only physical storage before.',
            ),
          ),
          QuestionRow(
            'What did you do for the team?',
            isOnlyBesideAnswer: true,
            answer: BodyText(
              'On the side, I taught Compose to our team of seven, and we '
              'started building new projects with it.',
            ),
          ),
          QuestionRow(
            'What was the hardest part?',
            answer: BodyText(
              'Tracing critical bugs in the services that update the tablets '
              'and repair their apps, navigation included. Once I’d fixed '
              'them, I added logging that surfaces silent failures early, so '
              'the team sees problems in Crashlytics before drivers report '
              'them.',
            ),
          ),
        ],
      ),
      Entry(
        title: 'Assistive voice app',
        details: 'Uptarget.co · 2020–2021 · Android',
        demo: const SpeechDemo(),
        demoSide: .left,
        children: [
          const BodyText(
            'This app is for people whose speech is hard to understand. It '
            'learns how one person talks, then says their words out loud and '
            'helps them control their smart home.',
          ),
          const BodyText(
            'This was the first app I built completely from scratch. iOS had '
            'a six-month head start, but within nine months of starting, '
            'Android matched it feature for feature. Every screen had to work '
            'with very large text and large touch targets, and still look '
            'good. I also owned the integration of proprietary speech '
            'recognition modules.',
          ),
          QuestionList(
            questions: [
              const Question(
                'How does the app learn to understand someone?',
                answer: BodyText(
                  'You say each phrase the app gives you 10 to 20 times. A '
                  'server trains a speech model on your recordings, just for '
                  'you. The model then downloads to your phone and works '
                  'offline.',
                ),
              ),
              Question(
                'What surprised you most about building an app from scratch?',
                answer: BodyText.rich([
                  const TextSpan(
                    text:
                        'How much boilerplate you get from following the '
                        'usual architecture advice. For instance, in many '
                        'Android apps, the domain layer only passes calls to '
                        'the repository and data back. I started with a use '
                        'case for everything, but soon removed all except the '
                        'few with real logic. There’s a ',
                  ),
                  LinkSpan(
                    'good discussion about this',
                    uri: Uri.parse(
                      'https://github.com/android/nowinandroid/discussions/1273',
                    ),
                  ),
                  const TextSpan(text: ' in Google’s Now in Android project.'),
                ]),
              ),
            ],
          ),
        ],
      ),
      Entry(
        title: 'Parental control app',
        details: 'Kidslox · 2018–2020 · Android',
        demo: const ScreenTimeDemo(),
        children: [
          const BodyText(
            'I was one of four Android developers who modernized Kidslox, a '
            'screen time app with over a million downloads. Together, we '
            'moved it to Clean Architecture and MVVM, redesigned the whole '
            'UI, raised test coverage from 20% to 50%, and added a family '
            'locator.',
          ),
          TextLink(
            'Kidslox on Google Play',
            uri: Uri.parse(
              'https://play.google.com/store/apps/details?id=com.kidslox.app',
            ),
          ),
        ],
      ),
    ],
  );
}
