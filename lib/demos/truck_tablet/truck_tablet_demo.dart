import 'package:flutter/widgets.dart';

import '../app_demo.dart';
import '../device_kind.dart';
import 'launcher_content.dart';
import 'launcher_screen.dart';

class TruckTabletDemo extends AppDemo {
  const TruckTabletDemo();

  @override
  String get id => 'truck-tablet';

  @override
  DeviceKind get device => .tablet;

  @override
  String get note => LauncherContent.note;

  @override
  String get semanticLabel => LauncherContent.semanticLabel;

  @override
  bool get isInteractive => false;

  @override
  Widget buildScreen({required bool hasBeenSeen}) =>
      LauncherScreen(hasBeenSeen: hasBeenSeen);
}
