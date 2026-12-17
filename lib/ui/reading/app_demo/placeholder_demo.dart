import 'package:flutter/widgets.dart';

import '../../../demos/app_demo.dart';
import '../../../demos/device_kind.dart';
import '../../../demos/moment_controller.dart';

/// A blank device that holds the place of an app demo. Its [note] says what
/// the demo will show.
class PlaceholderDemo extends AppDemo<Never> {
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
  List<Never> get moments => const [];

  @override
  Widget buildScreen(MomentController<Never> momentController) =>
      const SizedBox.shrink();
}
