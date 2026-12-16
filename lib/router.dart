import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'scene/remove_loading_notice.dart'
    if (dart.library.js_interop) 'scene/remove_loading_notice_web.dart';
import 'ui/site_license_page.dart';
import 'ui/site_page.dart';
import 'ui/site_privacy_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    // Send only unknown paths home. go_router sets the error only when no
    // route matches the path.
    redirect: (_, state) => state.error == null
        ? null
        : Uri(
            path: SitePage.path,
            fragment: state.uri.hasFragment ? state.uri.fragment : null,
          ).toString(),
    routes: [
      GoRoute(
        path: SitePage.path,
        pageBuilder: (_, _) =>
            const NoTransitionPage(child: _BuiltWhenFirstOnTop(SitePage())),
        routes: [
          GoRoute(
            path: SiteLicensePage.path,
            builder: (_, _) => const SiteLicensePage(),
          ),
          GoRoute(
            path: SitePrivacyPage.path,
            builder: (_, _) => const SitePrivacyPage(),
          ),
        ],
      ),
    ],
  );

  // Remove the loading notice on every page except SitePage. The notice
  // covers the wait for the scene, and only SitePage shows the scene.
  void removeNoticeOffSitePage() {
    if (router.state.uri.path != SitePage.path) removeLoadingNotice();
  }

  router.routerDelegate.addListener(removeNoticeOffSitePage);
  ref.onDispose(router.dispose);
  return router;
});

/// On a direct visit to a route above the site's page, Flutter builds the
/// site's page but does not lay it out. Two parts of the page read their
/// layout after each build: the reading screen measures its sections, and
/// Flutter's text selection sorts its parts by their place on the screen.
/// Both fail without a layout. This builds the page after it first shows.
class _BuiltWhenFirstOnTop extends HookWidget {
  const _BuiltWhenFirstOnTop(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasBeenOnTop = useRef(false);
    hasBeenOnTop.value |= ModalRoute.isCurrentOf(context) ?? true;
    return hasBeenOnTop.value ? child : const SizedBox.shrink();
  }
}
