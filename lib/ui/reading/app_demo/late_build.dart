import 'dart:collection';

import 'package:flutter/scheduler.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows nothing until it is this app demo's turn to build, then what
/// [builder] builds. The demos take turns, one per frame. Without this, the
/// demos delay the page's first frame.
class LateBuild extends HookConsumerWidget {
  const LateBuild({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTurnReached = useState(false);
    final queue = ref.watch(_demoBuildQueueProvider);
    useEffect(() {
      void build() => isTurnReached.value = true;
      queue.add(build);
      return () => queue.remove(build);
    }, [queue]);
    return isTurnReached.value ? builder(context) : const SizedBox.shrink();
  }
}

final _demoBuildQueueProvider = Provider((ref) => _DemoBuildQueue());

/// Gives app demos their turns to build: one per frame, after the frame in
/// which they ask, in the order that they ask.
class _DemoBuildQueue {
  final _waiting = Queue<VoidCallback>();
  var _isTurnScheduled = false;

  /// Calls [build] after a frame, when its turn comes.
  void add(VoidCallback build) {
    _waiting.add(build);
    _scheduleTurn();
  }

  void remove(VoidCallback build) => _waiting.remove(build);

  // Give turns after frames, not as idle tasks. Flutter runs an idle task
  // only while no ticker runs, and the scene's ticker runs whenever the
  // window has focus.
  void _scheduleTurn() {
    if (_isTurnScheduled || _waiting.isEmpty) return;
    _isTurnScheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _isTurnScheduled = false;
        if (_waiting.isNotEmpty) _waiting.removeFirst()();
        _scheduleTurn();
      })
      ..ensureVisualUpdate();
  }
}
