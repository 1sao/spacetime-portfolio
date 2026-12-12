import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/app_demo.dart';
import 'package:spacetime_portfolio/demos/device_kind.dart';
import 'package:spacetime_portfolio/demos/moment_controller.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/app_demo_view.dart';
import 'package:spacetime_portfolio/ui/theme.dart';
import 'package:spacetime_portfolio/viewport/window_size.dart';

void main() {
  testWidgets('the demo view keeps its size when the demo builds', (
    tester,
  ) async {
    await _pump(tester, const AppDemoView(demo: _TextDemo()));
    final sizeBeforeBuild = tester.getSize(find.byType(AppDemoView));
    expect(find.text('Inside'), findsNothing);

    await tester.pump();

    expect(find.text('Inside'), findsOneWidget);
    expect(tester.getSize(find.byType(AppDemoView)), sizeBeforeBuild);
  });

  testWidgets('select all leaves out the text of an app demo', (tester) async {
    await _pump(
      tester,
      const SelectionArea(
        child: Column(
          children: [
            Text('Beside'),
            AppDemoView(demo: _TextDemo()),
          ],
        ),
      ),
    );
    await tester.pump();

    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll();
    await tester.pump();

    bool isSelected(String text) => tester
        .renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .selections
        .isNotEmpty;
    expect(isSelected('Beside'), isTrue);
    expect(isSelected('Inside'), isFalse);
    expect(isSelected('Note'), isFalse);
  });

  testWidgets(
    "an app demo's scroll views do not take the page's primary scroll "
    'controller',
    (tester) async {
      await _pump(tester, const AppDemoView(demo: _TextDemo()));
      await tester.pump();

      final pageController = PrimaryScrollController.of(
        tester.element(find.byType(AppDemoView)),
      );
      expect(pageController.hasClients, isFalse);
    },
  );

  testWidgets('a tap on one demo hides the hint under every demo', (
    tester,
  ) async {
    await _pump(
      tester,
      const Column(
        children: [
          AppDemoView(demo: _TextDemo()),
          AppDemoView(demo: _TextDemo()),
        ],
      ),
    );
    await tester.pump();
    List<double> hintOpacities() => [
      for (final hint in tester.widgetList<AnimatedOpacity>(
        find.ancestor(
          of: find.text('Try interacting with the demo.'),
          matching: find.byType(AnimatedOpacity),
        ),
      ))
        hint.opacity,
    ];
    expect(hintOpacities(), [1, 1]);

    await tester.tap(find.text('Inside').first);
    await tester.pump();

    expect(hintOpacities(), [0, 0]);
  });
  testWidgets('a swipe over a demo that scrolls the page leaves the hint', (
    tester,
  ) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    await _pump(
      tester,
      const Column(
        children: [
          AppDemoView(demo: _TextDemo()),
          SizedBox(height: 3000),
        ],
      ),
      page: page,
    );
    await tester.pump();

    await tester.drag(find.text('Inside'), const Offset(0, -300));
    await tester.pump();

    expect(page.offset, greaterThan(0));
    final hint = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('Try interacting with the demo.'),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(hint.opacity, 1);
  });
}

/// A phone that shows "Inside" on its screen, in a scroll view.
class _TextDemo extends AppDemo<Never> {
  const _TextDemo();

  @override
  DeviceKind get device => .phone;

  @override
  String get note => 'Note';

  @override
  String get semanticLabel => 'A phone';

  @override
  List<Never> get moments => const [];

  @override
  Widget buildScreen(MomentController<Never> momentController) =>
      const SingleChildScrollView(child: Text('Inside'));
}

/// Pumps [content] at the top of a page in a window 800 pixels wide, which
/// [page] scrolls.
Future<void> _pump(
  WidgetTester tester,
  Widget content, {
  ScrollController? page,
}) async {
  const window = WindowSize(width: 800, smallHeight: 2000, largeHeight: 2000);
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [windowSizeProvider.overrideWithBuild((_, _) => window)],
      child: MaterialApp(
        theme: siteTheme(window.widthClass),
        home: SingleChildScrollView(
          controller: page,
          primary: false,
          child: content,
        ),
      ),
    ),
  );
}
