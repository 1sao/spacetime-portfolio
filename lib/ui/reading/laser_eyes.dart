import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'soft_light.dart';

/// Red light from the eyes of the square photo that this widget covers.
class LaserEyes extends HookWidget {
  const LaserEyes({super.key, required this.areLit, required this.pupils});

  final bool areLit;
  final List<FractionalOffset> pupils;

  @override
  Widget build(BuildContext context) {
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final power = useAnimationController(
      duration: const Duration(milliseconds: 150),
      reverseDuration: const Duration(milliseconds: 400),
    );
    final flicker = useAnimationController(
      duration: const Duration(milliseconds: 1150),
    );
    useEffect(() {
      if (areLit) {
        power.forward();
        isMotionReduced ? flicker.reset() : flicker.repeat();
      } else {
        power.reverse().then((_) => flicker.stop());
      }
      return null;
    }, [areLit, isMotionReduced]);

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: LaserEyesPainter(
            pupils: pupils,
            power: power,
            flicker: flicker,
          ),
        ),
      ),
    );
  }
}

class LaserEyesPainter extends CustomPainter {
  LaserEyesPainter({
    required this.pupils,
    required this.power,
    required this.flicker,
  }) : super(repaint: Listenable.merge([power, flicker]));

  final List<FractionalOffset> pupils;
  final Animation<double> power;
  final Animation<double> flicker;

  static const _maxFlickerGrowth = 0.08;

  /// The lights' radii are in fractions of the photo's width.
  static final _lights = [
    _light(const .square(0.058), const Color(0x80E60014)),
    _light(const .square(0.028), const Color(0xFFFF0A14)),
    _light(const .square(0.01), const Color(0xFFFFD8CC)),
    _light(const Size(0.085, 0.005), const Color(0xE6FF2828)),
  ];

  // Blend the light so that it only brightens what is under it. With the
  // default blend mode, it hides the eyes.
  static SoftLight _light(Size radii, Color color) =>
      SoftLight(radii, color, blendMode: .screen);

  @override
  void paint(Canvas canvas, Size size) {
    if (power.isDismissed) return;
    for (final pupil in pupils) {
      final center = pupil.alongSize(size);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(size.width)
        ..scale(1 + _maxFlickerGrowth * _flickerWave);
      for (final light in _lights) {
        light.paint(canvas, .zero, opacity: power.value);
      }
      canvas.restore();
    }
  }

  // Multiply two waves, so that the flicker does not look regular. Both have
  // a whole number of cycles, so it repeats without a jump.
  double get _flickerWave =>
      math.sin(2 * 2 * math.pi * flicker.value) *
      math.sin(5 * 2 * math.pi * flicker.value);

  @override
  bool shouldRepaint(LaserEyesPainter oldDelegate) =>
      pupils != oldDelegate.pupils ||
      power != oldDelegate.power ||
      flicker != oldDelegate.flicker;
}
