import 'package:flutter/widgets.dart';

import '../app_demo.dart';
import '../device_kind.dart';
import 'screen_time_content.dart';
import 'today_screen.dart';

class ScreenTimeDemo extends AppDemo {
  const ScreenTimeDemo();

  @override
  String get id => 'screen-time';

  @override
  DeviceKind get device => .phone;

  @override
  String get note => ScreenTimeContent.note;

  @override
  String get semanticLabel => ScreenTimeContent.semanticLabel;

  @override
  Widget buildScreen({required bool hasBeenSeen}) => const TodayScreen();
}
