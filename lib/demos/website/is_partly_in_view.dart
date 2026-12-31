import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../ui/shows_box.dart';
import '../../viewport/window_size.dart';

bool useIsPartlyInView(WidgetRef ref) {
  final isPartlyInView = useState(false);
  final context = useContext();
  final position = Scrollable.of(context).position;
  // Take the window's own size. MediaQuery gives the size of the device's
  // screen here.
  final windowSize = ref.watch(windowSizeProvider);
  useEffect(() {
    void update() {
      if (!context.mounted) return;
      isPartlyInView.value = position.shows(
        context.findRenderObject()! as RenderBox,
      );
    }

    position.addListener(update);
    // Check once after layout, because the widget can come into view without a
    // scroll: when it is built, or when the window changes its size.
    WidgetsBinding.instance.addPostFrameCallback((_) => update());
    return () => position.removeListener(update);
  }, [position, windowSize]);
  return isPartlyInView.value;
}
