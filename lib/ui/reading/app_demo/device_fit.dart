import '../../../demos/device_kind.dart';
import '../../../utils/coerce.dart';
import '../../../viewport/window_size.dart';
import 'device_frame.dart';

extension DeviceFit on DeviceKind {
  /// The scale of this device's [DeviceFrame] in [pose] on the reading
  /// screen, in a space [maxWidth] wide: 1 is the frame's own size.
  double fittedScale({
    required WidthClass widthClass,
    required DevicePose pose,
    required double maxWidth,
  }) {
    final maxScale = switch (this) {
      .phone => widthClass == .compact ? 0.74 : 0.7,
      .tablet => 1.0,
    };
    return (maxWidth / DeviceFrame.sizeOf(this, pose).width).coerceAtMost(
      maxScale,
    );
  }
}
