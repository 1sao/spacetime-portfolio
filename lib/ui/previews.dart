import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../demos/android/android_screen.dart';
import '../demos/device_kind.dart';
import '../scene/page_scroll.dart';
import '../scene/remove_loading_notice.dart'
    if (dart.library.js_interop) '../scene/remove_loading_notice_web.dart';
import '../viewport/window_size.dart';
import 'colors.dart';
import 'theme.dart';
import 'type.dart';

final class ReadingPreview extends MultiPreview {
  const ReadingPreview(this.group);

  final String group;

  @override
  List<Preview> get previews => [
    Preview(
      group: group,
      name: 'Compact',
      size: const Size.fromWidth(346),
      wrapper: onPhone,
    ),
    Preview(
      group: group,
      name: 'Expanded',
      size: const Size.fromWidth(640),
      wrapper: onWideWindow,
    ),
  ];
}

/// A part of the page on the page's background, in a phone and in a wide
/// window.
final class PagePreview extends MultiPreview {
  const PagePreview(this.group);

  final String group;

  @override
  List<Preview> get previews => [
    Preview(
      group: group,
      name: 'Compact',
      size: const Size(390, 844),
      wrapper: phonePage,
    ),
    Preview(
      group: group,
      name: 'Expanded',
      size: const Size(1280, 800),
      wrapper: wideWindowPage,
    ),
  ];
}

/// A part of an app demo at the top of a phone's screen.
final class PhoneScreenPreview extends Preview {
  const PhoneScreenPreview(String group, {super.name})
    : super(group: group, wrapper: onPhoneScreen);
}

/// An app demo on a tablet's screen.
final class TabletScreenPreview extends Preview {
  const TabletScreenPreview(String group)
    : super(group: group, wrapper: onTabletScreen);
}

const _phone = WindowSize(width: 390, smallHeight: 844, largeHeight: 844);
const _wideWindow = WindowSize(width: 1280, smallHeight: 800, largeHeight: 800);

Widget onPhone(Widget child) => _onPanel(_phone, child);

Widget onWideWindow(Widget child) => _onPanel(_wideWindow, child);

Widget phonePage(Widget child) => _page(_phone, child);

Widget wideWindowPage(Widget child) => _page(_wideWindow, child);

Widget onPhoneScreen(Widget child) => _site(
  _phone,
  AndroidScreen(
    size: DeviceKind.phone.screenSize,
    child: Align(alignment: .topCenter, child: child),
  ),
);

Widget onTabletScreen(Widget child) => _site(
  _wideWindow,
  AndroidScreen(size: DeviceKind.tablet.screenSize, child: child),
);

Widget _onPanel(WindowSize window, Widget child) => _site(
  window,
  ColoredBox(
    color: SiteColors.panel,
    child: Padding(padding: const EdgeInsets.all(24), child: child),
  ),
);

Widget _page(WindowSize window, Widget child) => _site(
  window,
  ColoredBox(
    color: SiteColors.deepSpace,
    child: Consumer(
      builder: (context, ref, _) => SingleChildScrollView(
        controller: ref.watch(pageScrollControllerProvider),
        child: child,
      ),
    ),
  ),
);

// The previewer bundles the site's fonts under the package's name, so the
// families that the styles name are not there until this loads them.
final Future<void> _siteFonts = Future.wait([
  for (final (family, file) in [
    (SiteFonts.saira, 'Saira.ttf'),
    (SiteFonts.atkinson, 'AtkinsonHyperlegibleNext.ttf'),
    ('Roboto', 'AtkinsonHyperlegibleNext.ttf'),
  ])
    (FontLoader(
          family,
        )..addFont(rootBundle.load('packages/spacetime_portfolio/fonts/$file')))
        .load(),
]);

Widget _site(WindowSize window, Widget child) {
  unawaited(_siteFonts);
  // Remove the loading notice of web/index.html: the previewer serves that
  // page too. Without this, the notice covers the previews.
  removeLoadingNotice();
  return ProviderScope(
    overrides: [windowSizeProvider.overrideWithBuild((_, _) => window)],
    child: Theme(data: siteTheme(window.widthClass), child: child),
  );
}
