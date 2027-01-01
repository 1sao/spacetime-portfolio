import '../../space/camera/camera.dart';
import '../../viewport/window_size.dart';

extension DistanceOffScreen on Screen {
  /// How far the Landing's hole and bodies move to leave the screen, in
  /// logical pixels. A column of bodies is taller than a row, so it moves
  /// farther.
  double get landingDistanceOffScreen =>
      height *
      switch (WidthClass.of(width).landingNavigationOrientation) {
        .horizontal => 1.15,
        .vertical => 2.6,
      };
}
