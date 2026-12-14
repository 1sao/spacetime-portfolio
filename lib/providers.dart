import 'package:riverpod/riverpod.dart';

import 'content/content.dart';
import 'content/site_content.dart';
import 'scene/pixel_art/close_up.dart';
import 'space/system/body.dart';
import 'space/system/system.dart';

final sectionsProvider = Provider<List<Section>>((ref) => sections);

final bodiesProvider = Provider<Map<SectionId, Body>>(
  (ref) => ref.watch(isCloseUpProvider) ? closeUpBodies : bodies,
);

/// In page order.
final bodiesBySectionProvider = Provider<Map<Section, Body>>((ref) {
  final bodies = ref.watch(bodiesProvider);
  return {
    for (final section in ref.watch(sectionsProvider))
      section: ?bodies[section.id],
  };
});
