import 'package:flutter/widgets.dart';

import '../app_demo.dart';
import '../device_kind.dart';
import '../moment_controller.dart';
import 'loyalty_content.dart';
import 'loyalty_screen.dart';

class LoyaltyDemo extends AppDemo<Never> {
  const LoyaltyDemo();

  @override
  String get id => 'loyalty';

  @override
  DeviceKind get device => .phone;

  @override
  String get note => LoyaltyContent.note;

  @override
  String get semanticLabel => LoyaltyContent.semanticLabel;

  @override
  List<Never> get moments => const [];

  @override
  Widget buildScreen(MomentController<Never> momentController) =>
      const LoyaltyScreen();
}
