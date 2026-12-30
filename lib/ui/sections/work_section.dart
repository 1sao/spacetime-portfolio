import 'package:material_ui/material_ui.dart';

import '../../demos/loyalty/loyalty_demo.dart';
import '../../demos/screen_time/screen_time_demo.dart';
import '../../demos/speech/speech_demo.dart';
import '../../demos/truck_tablet/truck_tablet_demo.dart';
import '../reading/body_text.dart';
import '../reading/entry.dart';
import '../reading/question_row.dart';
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
            '[What the client needed, what the team built, and my part in it. '
            'Who uses the app, how many of them there are, and which screen I '
            'owned from the design to the release. Then two or three '
            'sentences on what makes that screen hard to build: what changes '
            'in it, what has to stay in place while it changes, and what the '
            'visitor of the screen notices. After that, how I solved it, in '
            'words that a reader who is not a developer can follow. Last, '
            'what this screen did first in the app.]',
          ),
          BodyText(
            '[What I did for the team besides the code: a tool that I tried '
            'first, how I showed it to the others, and what they changed '
            'after it. One result with a number, such as how many people use '
            'it now.]',
          ),
          BodyText(
            '[The hardest technical part. What the public libraries could not '
            'do, what I built instead, and how it stays in step with a list '
            'whose items change while the customer scrolls it. Then what went '
            'wrong in my first version, how I found the cause, and what a '
            'reader can use from it in an app of their own.]',
          ),
          BodyText(
            '[What I would do differently today, and why. One sentence on '
            'what I learned from the design, and one on what I learned from '
            'the numbers after the release. Then where the app is now, what '
            'the team works on next, and which of my decisions are still in '
            'it. Last, a sentence on what I took from this project into the '
            'next one.]',
          ),
        ],
      ),
      Entry(
        title: 'Truck tablets',
        details: '[Client] · [Years] · [Platforms]',
        demo: TruckTabletDemo(),
        children: [
          QuestionRow(
            '[Question]',
            isOnlyBesideAnswer: true,
            answer: BodyText(
              '[The problem in the cab, and how the app solved it: what the '
              'drivers had before, what went wrong on the road, and what the '
              'tablets do now. One sentence on the part of it that I designed '
              'or built almost alone.]',
            ),
          ),
          QuestionRow(
            '[Question]',
            isOnlyBesideAnswer: true,
            answer: BodyText(
              '[The bugs that took the longest to find: where they were, what '
              'they broke for the drivers, and how I found them. Then what I '
              'added so that the team sees the next one before a driver '
              'reports it.]',
            ),
          ),
          QuestionRow(
            '[Question]',
            isOnlyBesideAnswer: true,
            answer: BodyText(
              '[What I did for the team besides the code, and what they do '
              'now because of it.]',
            ),
          ),
        ],
      ),
      Entry(
        title: 'Speech trainer',
        details: '[Client] · [Years] · [Platforms]',
        demo: SpeechDemo(),
        children: [
          BodyText(
            '[Who uses it and what it trains. What is hard for these people '
            'about other apps, and what this app does for them at home, with '
            'their family and with their devices.]',
          ),
          BodyText(
            '[The state of the app when I started, and how much of it I '
            'built. What each screen had to work with, such as large text and '
            'large touch targets, and how it still looks good. Then the part '
            'under the screens: what runs on the phone, what runs on the '
            'server, and what I had to work out on my own. One sentence on '
            'how long it took, next to the same app on another platform.]',
          ),
          BodyText(
            '[How the app learns from one person. What that person does '
            'first, how long it takes, where the learning happens, and what '
            'works without a connection after it.]',
          ),
          BodyText(
            '[What surprised me most in this project. The advice that I '
            'followed at the start, the problem that I found with it, and '
            'what I removed. Then what I kept, and why it earned its place. '
            'One or two sentences on what I do now in a new project, and '
            'where a reader can find a longer discussion of the same '
            'question.]',
          ),
        ],
      ),
      Entry(
        title: 'Parental control',
        details: '[Years] · [Platforms]',
        demo: ScreenTimeDemo(),
        children: [
          BodyText(
            '[What the app does for parents, and my part in it: the screens I '
            'designed again, the code I moved to a new architecture, and the '
            'feature I added. One result that a number or a store rating '
            'shows.]',
          ),
        ],
      ),
    ],
  );
}
