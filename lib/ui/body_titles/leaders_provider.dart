import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../scene/frame_loop.dart';
import 'leader.dart';
import 'title_layout.dart';

/// The [ValueListenable] may change every frame.
final leadersListenableProvider =
    Provider.autoDispose<ValueListenable<List<Leader>?>>((ref) {
      final frame = ref.watch(frameSnapshotListenableProvider);
      final layout = ref.watch(titleLayoutProvider);

      final leaders = ValueNotifier(layout.leadersIn(frame.value));
      void update() => leaders.value = layout.leadersIn(frame.value);
      frame.addListener(update);
      ref.onDispose(() {
        frame.removeListener(update);
        leaders.dispose();
      });
      return leaders;
    });
