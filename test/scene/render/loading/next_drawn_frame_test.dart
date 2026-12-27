import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/render/loading/next_drawn_frame_web.dart';

void main() {
  void reportDrawn(WidgetTester tester, {required int frameNumber}) =>
      tester.platformDispatcher.onReportTimings!([
        FrameTiming(
          vsyncStart: 0,
          buildStart: 0,
          buildFinish: 0,
          rasterStart: 0,
          rasterFinish: 0,
          rasterFinishWallTime: 0,
          frameNumber: frameNumber,
        ),
      ]);

  testWidgets('the wait ends when a new frame is drawn, not an old one', (
    tester,
  ) async {
    final lastFrame = tester.platformDispatcher.frameData.frameNumber;
    var isDrawn = false;
    unawaited(nextDrawnFrame().then((_) => isDrawn = true));

    await tester.pump();
    reportDrawn(tester, frameNumber: lastFrame);
    await tester.pump();
    expect(isDrawn, isFalse);

    reportDrawn(tester, frameNumber: lastFrame + 1);
    await tester.pump();
    expect(isDrawn, isTrue);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the wait ends in a timeout if no frame is drawn, but not while '
      'the tab has no frames', (tester) async {
    Object? error;
    unawaited(nextDrawnFrame().catchError((Object e) => error = e));

    await tester.binding.delayed(const Duration(minutes: 1));
    expect(error, isNull);

    await tester.pump();
    await tester.pump(const Duration(minutes: 1));
    expect(error, isA<TimeoutException>());
    expect(tester.hasRunningAnimations, isFalse);
  });
}
