import 'package:flutter/semantics.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/colors.dart';
import '../../ui/keyboard_focus_painter.dart';
import '../../ui/previews.dart';
import '../../ui/type.dart';
import 'loyalty_brand.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';
import 'shown_brand.dart';

/// A radio's tuning scale that changes the loyalty app's brand.
class BrandScale extends ConsumerWidget {
  const BrandScale({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shownBrand = ref.watch(shownBrandProvider);
    return Semantics(
      label: LoyaltyContent.brandScaleLabel,
      child: RadioGroup<LoyaltyBrand>(
        groupValue: shownBrand,
        onChanged: (brand) =>
            ref.read(shownBrandProvider.notifier).brand = brand!,
        child: Stack(
          alignment: .center,
          children: [
            _Ruler(needleBrand: shownBrand),
            // Put the middle radio first, behind the outer ones. Without this,
            // it takes the taps on their marks at large text sizes.
            const _BrandRadio(.sagittarius, namePosition: .above),
            const Row(
              children: [
                Expanded(child: _BrandRadio(.marineris, namePosition: .below)),
                Expanded(child: _BrandRadio(.orion, namePosition: .below)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _NamePosition { above, below }

class _BrandRadio extends HookWidget {
  const _BrandRadio(this.brand, {required this.namePosition});

  final LoyaltyBrand brand;
  final _NamePosition namePosition;

  @override
  Widget build(BuildContext context) {
    final focusNode = useFocusNode();
    final radio = Semantics(
      label: brand.fullName,
      sortKey: OrdinalSortKey(brand.index.toDouble()),
      child: RawRadio<LoyaltyBrand>(
        value: brand,
        groupRegistry: RadioGroup.maybeOf(context),
        focusNode: focusNode,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        toggleable: false,
        autofocus: false,
        enabled: true,
        builder: (context, radio) {
          final name = _Name(brand.shortName, states: radio.states);
          // Take taps on the brand's mark, which the ruler draws. Without
          // this, only a tap on the name picks the brand.
          return Listener(
            behavior: .opaque,
            child: Column(
              children: [
                if (namePosition == .above) name,
                const SizedBox(
                  width: kMinInteractiveDimension,
                  height: _Ruler.height,
                ),
                if (namePosition == .below) name,
              ],
            ),
          );
        },
      ),
    );
    // Balance the name with an empty line on the other side of the ruler.
    // Without this, the name lies over the ruler.
    const emptyLine = _Name('', states: {});
    return Column(
      mainAxisSize: .min,
      children: [
        if (namePosition == .below) emptyLine,
        radio,
        if (namePosition == .above) emptyLine,
      ],
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.name, {required this.states});

  final String name;
  final Set<WidgetState> states;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(vertical: 8),
    child: ExcludeSemantics(
      child: CustomPaint(
        foregroundPainter: states.contains(WidgetState.focused)
            ? const KeyboardFocusPainter(borderRadius: .all(.circular(3)))
            : null,
        child: Text(
          name,
          style: context.type.listLabel.copyWith(
            color: states.contains(WidgetState.selected)
                ? SiteColors.lampWhite
                : SiteColors.dialGray,
          ),
        ),
      ),
    ),
  );
}

class _Ruler extends StatelessWidget {
  const _Ruler({required this.needleBrand});

  final LoyaltyBrand needleBrand;

  static const height = 20.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: CustomPaint(
      painter: const _TickPainter(),
      child: AnimatedAlign(
        duration: LoyaltyTheme.blendTimeOf(context),
        curve: LoyaltyTheme.blendCurve,
        alignment: FractionalOffset(needleBrand.markPosition, 0.5),
        child: const ColoredBox(
          color: SiteColors.signalAmber,
          child: SizedBox(width: 2, height: height),
        ),
      ),
    ),
  );
}

class _TickPainter extends CustomPainter {
  const _TickPainter();

  static const _gapCount = 36;

  @override
  void paint(Canvas canvas, Size size) {
    void drawTick(
      double position, {
      required double height,
      required Color color,
    }) => canvas.drawRect(
      .fromCenter(
        center: Offset(size.width * position, size.height / 2),
        width: 1,
        height: height,
      ),
      Paint()..color = color,
    );

    for (var i = 0; i <= _gapCount; i++) {
      drawTick(i / _gapCount, height: 6, color: SiteColors.scaleTick);
    }
    for (final brand in LoyaltyBrand.values) {
      drawTick(brand.markPosition, height: 14, color: SiteColors.dialGray);
    }
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) => false;
}

extension on LoyaltyBrand {
  /// Where the brand's mark is: 0 is the ruler's left end, 1 its right end.
  double get markPosition => switch (this) {
    .marineris => 1 / 4,
    .sagittarius => 1 / 2,
    .orion => 3 / 4,
  };
}

@ReadingPreview('BrandScale')
Widget brandScalePreview() => const BrandScale();
