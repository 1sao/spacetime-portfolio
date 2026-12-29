import 'package:flutter/scheduler.dart';

/// This version lets the app run off the web, where the tests run. It waits
/// only for the frame to end, because tests report no [FrameTiming].
Future<void> nextDrawnFrame() => SchedulerBinding.instance.endOfFrame;
