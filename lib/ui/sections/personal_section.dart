import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../demos/website/site_screenshot.dart';
import '../../demos/website/website_demo.dart';
import '../reading/body_text.dart';
import '../reading/entry.dart';
import '../reading/heading.dart';
import '../reading/link_span.dart';
import '../reading/question_row.dart';
import '../reading/section_frame.dart';
import '../reading/section_heading.dart';
import '../spacing.dart';
import '../type.dart';

class PersonalSection extends ConsumerWidget {
  const PersonalSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SectionFrame(
    heading: const SectionHeading(.personal),
    spacing: SiteSpacing.entryGap,
    children: [
      Entry(
        title: 'This website',
        details: '2027 · Flutter, GLSL',
        demo: ref.watch(siteScreenshotProvider.select((it) => it.hasError))
            ? null
            : const WebsiteDemo(),
        children: [
          QuestionRow(
            'What is this charming website?',
            answer: Column(
              crossAxisAlignment: .start,
              spacing: SiteSpacing.paragraph,
              children: [
                const BodyText(
                  'I wanted to play around with gravitational lensing, so I '
                  'built a website around it with Flutter for web. The black '
                  'hole behind this text bends the light of everything around '
                  'it, stars, planets, and all. I’m especially proud of what '
                  'happens when you drag the sky on the opening screen. I '
                  'sometimes find myself playing with it mindlessly instead of '
                  'doing something useful.',
                ),
                BodyText.rich([
                  const TextSpan(
                    text:
                        'Everything in the background is painted with GLSL '
                        'shaders. I’m truly thankful to the folks on ',
                  ),
                  LinkSpan(
                    'Shadertoy',
                    uri: Uri.parse('https://www.shadertoy.com'),
                  ),
                  const TextSpan(
                    text:
                        ' for sharing such ingenious shaders, which I could '
                        'adapt to the pixel art style I was going for.',
                  ),
                ]),
              ],
            ),
          ),
          Heading(
            'Frequently asked questions (I ask myself these frequently)',
            level: 4,
            style: context.type.listLabel,
          ),
          const QuestionRow(
            'Why Flutter?',
            answer: BodyText(
              'I have experience with Compose Multiplatform and Flutter for '
              'mobile apps, but not for web, and I make it a point to '
              'challenge myself with each new project I build. Could it have '
              'been built with plain old React instead? Sure, but Google '
              'Earth uses Flutter, and there are planets on this website '
              'too, so it kinda fits...',
            ),
          ),
          QuestionRow(
            'How does Flutter fare on the web?',
            answer: BodyText.rich([
              const TextSpan(text: 'Shaders get '),
              LinkSpan(
                'limited support',
                uri: Uri.parse(
                  'https://docs.flutter.dev/ui/design/graphics/fragment-shaders',
                ),
                punctuation: '.',
              ),
              const TextSpan(text: ' A mouse wheel '),
              LinkSpan(
                'jumps instead of gliding',
                uri: Uri.parse(
                  'https://github.com/flutter/flutter/issues/32120',
                ),
                punctuation: ',',
              ),
              const TextSpan(
                text: ' and a slightly diagonal swipe on a trackpad ',
              ),
              LinkSpan(
                'scrolls the wrong list',
                uri: Uri.parse(
                  'https://github.com/flutter/flutter/issues/143276',
                ),
                punctuation: '.',
              ),
              const TextSpan(
                text:
                    ' I could fix the scrolling, but some limitations are '
                    'there to stay. Flutter paints the whole page as one big '
                    'picture, so the browser ',
              ),
              LinkSpan(
                'doesn’t see any text',
                uri: Uri.parse(
                  'https://github.com/flutter/flutter/issues/65504',
                ),
              ),
              const TextSpan(
                text: ' in it (please don’t try to use its search!).',
              ),
            ]),
          ),
          QuestionRow(
            'Why shaders and not a 3D or game engine?',
            answer: BodyText.rich([
              const TextSpan(
                text:
                    'I find procedural generation fascinating, and shaders are '
                    'one of the simpler ways to get the look I wanted '
                    'procedurally. I’m humbly following in the footsteps of ',
              ),
              LinkSpan(
                '.kkrieger',
                uri: Uri.parse('https://en.wikipedia.org/wiki/.kkrieger'),
                punctuation: ',',
              ),
              const TextSpan(
                text:
                    ' a first-person shooter that takes up just 97,280 bytes. '
                    'All the images on this website add up to less than 80 KB, '
                    'but it takes its sweet time to generate everything else.',
              ),
            ]),
          ),
          const QuestionRow(
            'Is the black hole real physics?',
            answer: BodyText(
              'It’s closer than it has any business being. It’s ray '
              'marched, so the light is followed step by step along its '
              'curved path around the hole. I started from nethe550’s '
              '“Black Hole” shader and built the rest of the scene around '
              'it. For pixel art, an easier approximation would probably '
              'have been enough, but I wanted it as photoreal as pixel art '
              'can be.',
            ),
          ),
        ],
      ),
    ],
  );
}
