import 'package:material_ui/material_ui.dart';

import 'site_page.dart';

class SiteLicensePage extends StatelessWidget {
  const SiteLicensePage({super.key});

  /// Relative to [SitePage.path], because the route is under it.
  static const path = 'licenses';
  static final uri = Uri(path: '${SitePage.path}$path');

  @override
  Widget build(BuildContext context) => const LicensePage();
}
