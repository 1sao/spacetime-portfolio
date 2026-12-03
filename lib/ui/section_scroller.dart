import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../content/content.dart';
import '../providers.dart';
import '../scene/framing/reading_screen_geometry.dart';
import '../scene/framing/scroll_script_provider.dart';
import '../scene/page_scroll.dart';
import '../space/scroll/scroll_script.dart';

final sectionScrollerProvider = Provider<SectionScroller>(SectionScroller.new);

class SectionScroller {
  SectionScroller(this._ref);

  final Ref _ref;

  /// Scrolls to section [id]'s heading, but stays in the range where the
  /// camera shows its body. Does nothing before the reading screen measures
  /// its sections.
  void scrollTo(SectionId id) {
    final geometry = _ref.read(measuredReadingScreenGeometryProvider);
    if (geometry == null) return;
    final index = _ref
        .read(sectionsProvider)
        .indexWhere((section) => section.id == id);
    final hold = _ref
        .read(scrollScriptProvider)
        .cues
        .whereType<Hold>()
        // The Landing is the first hold, find the hold for this section.
        .elementAt(index + 1);
    _ref
        .read(pageScrollControllerProvider)
        .animateTo(
          hold.scrollOffsets.clamp(
            geometry.sectionTops[index] - _marginAboveSection,
          ),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
  }
}

const _marginAboveSection = 40.0;
