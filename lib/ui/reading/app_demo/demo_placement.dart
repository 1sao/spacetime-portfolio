import '../../../demos/device_kind.dart';
import '../../../viewport/window_size.dart';

/// The side of an entry's text for its app demo, where the two fit side by
/// side.
enum DemoSide { left, right }

/// Where an entry shows its app demo.
enum DemoPlacement {
  /// Left of the entry's heading and text.
  leftOfText,

  /// Right of the entry's heading and text.
  rightOfText,

  /// Between the entry's heading and its text.
  aboveText;

  // TODO: Check the text beside the phone at a 1200 px window, where it is
  // 332 px wide (about 38 characters a line).
  static DemoPlacement of(
    WidthClass widthClass,
    DeviceKind device,
    DemoSide side,
  ) => switch ((widthClass, device, side)) {
    (.large, .phone, .left) => leftOfText,
    (.large, .phone, .right) => rightOfText,
    _ => aboveText,
  };
}
