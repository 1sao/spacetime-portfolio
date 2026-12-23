import 'package:flutter/widgets.dart';

import '../app_demo.dart';
import '../device_kind.dart';
import 'brand_scale.dart';
import 'loyalty_content.dart';
import 'loyalty_screen.dart';

class LoyaltyDemo extends AppDemo {
  const LoyaltyDemo();

  @override
  String get id => 'loyalty';

  @override
  DeviceKind get device => .phone;

  @override
  Widget get control => const BrandScale();

  @override
  String get note => LoyaltyContent.note;

  @override
  String get semanticLabel => LoyaltyContent.semanticLabel;

  @override
  Widget buildScreen({required bool hasBeenSeen}) =>
      LoyaltyScreen(hasBeenSeen: hasBeenSeen);
}
