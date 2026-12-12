import '../../../demos/device_kind.dart';
import '../../../viewport/window_size.dart';

/// Where an entry shows its app demo.
enum DemoPlacement {
  /// Right of the entry's heading and text.
  beside,

  /// Between the entry's heading and its text.
  above;

  // TODO: Check the text beside the phone at a 1200 px window, where it is
  // 268 px wide (about 30 characters a line).
  static DemoPlacement of(WidthClass widthClass, DeviceKind device) =>
      switch ((widthClass, device)) {
        (.large, .phone) => beside,
        _ => above,
      };
}
