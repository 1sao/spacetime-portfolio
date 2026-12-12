import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

/// A soft shade at the top of a list, which shows while the list is scrolled
/// under the bar above it.
class ScrolledUnderShade extends HookWidget {
  const ScrolledUnderShade({super.key, required this.scrollController});

  final ScrollController scrollController;

  static const _height = 10.0;

  @override
  Widget build(BuildContext context) {
    final isScrolledUnder = useListenableSelector(
      scrollController,
      () => scrollController.hasClients && scrollController.offset > 0,
    );
    final shadow = ColorScheme.of(context).shadow;
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: isScrolledUnder ? 1 : 0,
        duration: Durations.short4,
        child: SizedBox(
          height: _height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: .topCenter,
                end: .bottomCenter,
                colors: [
                  shadow.withValues(alpha: 0.14),
                  shadow.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
