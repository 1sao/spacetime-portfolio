import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../../smooth_wheel_scroll.dart';

/// Prevents a scrollable [child] from catching wheel scroll events that
/// originated outside of [child].
class WheelLatch extends HookWidget {
  const WheelLatch({super.key, required this.child});

  final Widget child;

  // End a transaction when the page stops after its last notch. While the
  // page moves, [child] can still slide under the pointer.
  static const transactionTimeout = SmoothWheelScroll.notchDuration;

  @override
  Widget build(BuildContext context) {
    final transactionStart = useState<_TransactionStart?>(null);
    final isEventOnChild = useRef(false);
    useEffect(() {
      Timer? transactionEnd;
      void onPointerEvent(PointerEvent event) {
        if (event is! PointerScrollEvent) return;
        transactionStart.value ??= isEventOnChild.value ? .child : .page;
        isEventOnChild.value = false;
        transactionEnd?.cancel();
        transactionEnd = Timer(
          transactionTimeout,
          () => transactionStart.value = null,
        );
      }

      final router = GestureBinding.instance.pointerRouter
        ..addGlobalRoute(onPointerEvent);
      return () {
        router.removeGlobalRoute(onPointerEvent);
        transactionEnd?.cancel();
      };
    }, const []);
    return IgnorePointer(
      ignoring: transactionStart.value == .page,
      // Mark a wheel event that hits [child]. Flutter calls this before the
      // global route above gets the same event.
      child: Listener(
        onPointerSignal: (event) {
          if (event is PointerScrollEvent) isEventOnChild.value = true;
        },
        child: child,
      ),
    );
  }
}

/// Where the wheel transaction that goes on now started.
enum _TransactionStart { page, child }
