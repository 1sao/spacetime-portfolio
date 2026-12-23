import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'loyalty_brand.dart';
import 'loyalty_theme.dart';
import 'shown_brand.dart';

/// Sweeps a new brand's logo over the old one, with a bar at the moving edge.
class BrandLogo extends ConsumerWidget {
  const BrandLogo({super.key});

  static const _size = Size(190, 36);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(shownBrandProvider);
    final blendTime = LoyaltyTheme.blendTimeOf(context);
    return SizedBox.fromSize(
      size: _size,
      child: AnimatedSwitcher(
        duration: blendTime,
        // Keep the old logos until the new one covers them. Without this, quick
        // brand changes leave a gap.
        reverseDuration: blendTime * 3,
        switchInCurve: LoyaltyTheme.blendCurve,
        transitionBuilder: _Sweep.new,
        child: _Logo(brand, key: ValueKey(brand)),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo(this.brand, {super.key});

  final LoyaltyBrand brand;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return SizedBox.fromSize(
      size: BrandLogo._size,
      child: ColoredBox(
        color: colors.surface,
        child: Align(
          alignment: .centerLeft,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: colors.primary, height: 1),
            child: brand.style.logo,
          ),
        ),
      ),
    );
  }
}

class _Sweep extends HookWidget {
  const _Sweep(this.logo, this.animation);

  final Widget logo;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    // Keep an old logo as wide as it was. Without this, it closes again while
    // the new logo sweeps over it.
    final widthFactor = useRef(0.0);
    widthFactor.value = math.max(widthFactor.value, useAnimation(animation));
    final bar = BorderSide(color: ColorScheme.of(context).primary, width: 3);
    return Align(
      alignment: .centerLeft,
      child: DecoratedBox(
        position: .foreground,
        decoration: BoxDecoration(
          border: Border(right: animation.status == .forward ? bar : .none),
        ),
        child: ClipRect(
          child: Align(
            alignment: .centerLeft,
            widthFactor: widthFactor.value,
            child: logo,
          ),
        ),
      ),
    );
  }
}

@PhoneScreenPreview('BrandLogo')
Widget brandLogoPreview() =>
    const LoyaltyTheme(child: Material(child: BrandLogo()));
