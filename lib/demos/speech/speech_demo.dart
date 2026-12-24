import 'package:flutter/widgets.dart';

import '../app_demo.dart';
import '../device_kind.dart';
import 'speak_screen.dart';
import 'speech_content.dart';

class SpeechDemo extends AppDemo {
  const SpeechDemo();

  @override
  String get id => 'speech';

  @override
  DeviceKind get device => .phone;

  @override
  String get note => SpeechContent.note;

  @override
  String get semanticLabel => SpeechContent.semanticLabel;

  @override
  bool get isInteractive => false;

  @override
  Widget buildScreen({required bool hasBeenSeen}) => const SpeakScreen();
}
