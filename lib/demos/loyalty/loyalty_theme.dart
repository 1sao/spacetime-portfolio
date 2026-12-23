import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'shown_brand.dart';

class LoyaltyTheme extends ConsumerWidget {
  const LoyaltyTheme({super.key, required this.child});

  final Widget child;

  static const blendCurve = Curves.easeInOutCubic;

  static Duration blendTimeOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? .zero
      : const Duration(milliseconds: 700);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(shownBrandProvider).style;
    final colors = style.colors;
    return AnimatedTheme(
      duration: blendTimeOf(context),
      curve: blendCurve,
      data: ThemeData(
        platform: Theme.of(context).platform,
        colorScheme: colors,
        textTheme: style.textTheme,
        // Show a press with only a faint ripple, because the ripple is over a
        // card's words and icons. Flutter's default gray makes them hard to
        // read.
        splashColor: colors.onSurface.withValues(alpha: 0.12),
        highlightColor: Colors.transparent,
        appBarTheme: AppBarThemeData(
          backgroundColor: colors.surface,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 3,
          shadowColor: colors.shadow,
        ),
        cardTheme: CardThemeData(
          color: style.cardColor,
          shape: style.cardShape,
        ),
        // Blend the buttons with the rest. Without this, their own animation
        // makes them late.
        textButtonTheme: const TextButtonThemeData(
          style: ButtonStyle(animationDuration: .zero),
        ),
        extensions: [style.look],
      ),
      child: child,
    );
  }
}
