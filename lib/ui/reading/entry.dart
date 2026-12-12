import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../demos/app_demo.dart';
import '../../demos/demo_moment.dart';
import '../../viewport/window_size.dart';
import '../previews.dart';
import '../spacing.dart';
import '../type.dart';
import 'app_demo/app_demo_view.dart';
import 'app_demo/demo_placement.dart';
import 'app_demo/placeholder_demo.dart';
import 'body_text.dart';
import 'heading.dart';

class Entry extends HookConsumerWidget {
  const Entry({
    super.key,
    required this.title,
    required this.details,
    required this.demo,
    required this.children,
  });

  final String title;
  final String details;
  final AppDemo<DemoMoment> demo;
  final List<Widget> children;

  static const _demoGap = 40.0;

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
    // Keep the demo's state when it moves between the row and the column.
    final demoViewKey = useMemoized(GlobalKey.new);
    final demoView = AppDemoView(key: demoViewKey, demo: demo);
    return switch (DemoPlacement.of(widthClass, demo.device)) {
      .beside => Row(
        crossAxisAlignment: .start,
        spacing: _demoGap,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: SiteSpacing.paragraph,
              children: [header, ...children],
            ),
          ),
          demoView,
        ],
      ),
      .above => Column(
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
