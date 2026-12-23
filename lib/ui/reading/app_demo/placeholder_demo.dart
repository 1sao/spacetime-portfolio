import 'package:flutter/widgets.dart';

import '../../../demos/app_demo.dart';
import '../../../demos/device_kind.dart';

/// A blank device that holds the place of an app demo. Its [note] says what
/// the demo will show.
class PlaceholderDemo extends AppDemo {
  const PlaceholderDemo({required this.device, required this.note});

  @override
  String get id => 'placeholder';

  @override
  final DeviceKind device;

  @override
  final String note;

  @override
  String get semanticLabel => note;

  @override
  bool get isInteractive => false;

  @override
  Widget buildScreen({required bool hasBeenSeen}) => const SizedBox.shrink();
}
