import 'dart:math' as math;

/// The cells around the equator of a body of [radius] art pixels, each about
/// an art pixel wide: `uSurfaceCells` in `shaders/include/planet_kepler.glsl`.
double surfaceCellsAround(double radius) =>
    math.max((2 * math.pi * radius).roundToDouble(), 4);
