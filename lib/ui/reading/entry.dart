import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../demos/app_demo.dart';
import '../../viewport/window_size.dart';
import '../previews.dart';
import '../spacing.dart';
import '../type.dart';
import 'app_demo/app_demo_view.dart';
import 'app_demo/demo_placement.dart';
import 'app_demo/placeholder_demo.dart';
import 'body_text.dart';
import 'follow_scroll.dart';
import 'heading.dart';

class Entry extends HookConsumerWidget {
  const Entry({
    super.key,
    required this.title,
    required this.details,
    required this.demo,
    this.demoSide = .right,
    required this.children,
  });

  final String title;
  final String details;
  final AppDemo? demo;

  /// Has no effect where the demo is above the text.
  final DemoSide demoSide;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.type;
    final widthClass = ref.watch(
      windowSizeProvider.select((window) => window.widthClass),
    );
    final header = Column(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        Heading(title, level: 3, style: type.entryHeading),
        Text(details, style: type.entryDetails),
      ],
    );
    final text = Column(
      crossAxisAlignment: .start,
      spacing: SiteSpacing.paragraph,
      children: [header, ...children],
    );
    final demo = this.demo;
    // Keep the demo's state when it moves between the row and the column.
    final demoViewKey = useMemoized(GlobalKey.new);
    if (demo == null) return text;
    final placement = DemoPlacement.of(widthClass, demo.device, demoSide);
    final demoView = AppDemoView(
      key: demoViewKey,
      demo: demo,
      placement: placement,
    );
    Widget buildRow(List<Widget> demoAndText) => Row(
      crossAxisAlignment: .start,
      spacing: SiteSpacing.columnGap,
      children: demoAndText,
    );
    final followingDemo = FollowScroll(child: demoView);
    // Make the text one group for screen readers. Without this, they read the
    // demo between two paragraphs, and at another place after each scroll.
    final textBesideDemo = Expanded(
      child: Semantics(container: true, explicitChildNodes: true, child: text),
    );
    return switch (placement) {
      .leftOfText => buildRow([followingDemo, textBesideDemo]),
      .rightOfText => buildRow([textBesideDemo, followingDemo]),
      .aboveText => Column(
        crossAxisAlignment: .start,
        spacing: SiteSpacing.paragraph,
        children: [
          header,
          Center(child: demoView),
          ...children,
        ],
      ),
    };
  }
}

@ReadingPreview('Entry')
Widget entryPreview() => const Entry(
  title: '[Project]',
  details: '[Client] · [Years] · [Platforms]',
  demo: PlaceholderDemo(device: .phone, note: '[App demo]'),
  children: [BodyText('[What the app does, and my part in it.]')],
);
