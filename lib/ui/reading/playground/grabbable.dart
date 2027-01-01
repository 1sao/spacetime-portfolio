import 'package:flutter/gestures.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

/// Tells where the pointer holds the [child].
class Grabbable extends HookWidget {
  const Grabbable({
    super.key,
    required this.onGrab,
    required this.onMove,
    required this.onRelease,
    required this.child,
  });

  final ValueChanged<Offset> onGrab;
  final ValueChanged<Offset> onMove;
  final VoidCallback onRelease;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isGrabbed = useState(false);
    final pointer = useRef(Offset.zero);
    final scroll = Scrollable.of(context).position;
    useEffect(() {
      if (!isGrabbed.value) return null;
      // Tell where the pointer is also after a scroll. Without this, a held
      // child scrolls away from the pointer.
      void notifyAfterLayout() =>
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && isGrabbed.value) onMove(pointer.value);
          });

      scroll.addListener(notifyAfterLayout);
      return () => scroll.removeListener(notifyAfterLayout);
    }, [scroll, isGrabbed.value]);

    void release() {
      isGrabbed.value = false;
      onRelease();
    }

    return MouseRegion(
      cursor: isGrabbed.value
          ? SystemMouseCursors.grabbing
          : SystemMouseCursors.grab,
      child: RawGestureDetector(
        behavior: .opaque,
        excludeFromSemantics: true,
        gestures: {
          _EagerPanGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<_EagerPanGestureRecognizer>(
                _EagerPanGestureRecognizer.new,
                (recognizer) => recognizer
                  ..onStart = (details) {
                    isGrabbed.value = true;
                    pointer.value = details.globalPosition;
                    onGrab(details.globalPosition);
                  }
                  ..onUpdate = (details) {
                    pointer.value = details.globalPosition;
                    onMove(details.globalPosition);
                  }
                  ..onEnd = ((_) => release())
                  ..onCancel = release,
              ),
        },
        child: child,
      ),
    );
  }
}

/// Takes the pointer at the press. Without this, a drag on a logo scrolls the
/// page or selects its text.
class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(.accepted);
  }
}
