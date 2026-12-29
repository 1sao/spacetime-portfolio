import 'dart:async';

import 'package:flutter/scheduler.dart';

/// Completes when a frame that starts after this call is on the screen. Throws
/// a [TimeoutException] if the browser draws none in [_maxWait].
///
/// [SchedulerBinding.endOfFrame] completes earlier: on the web, another thread
/// can still draw the frame for seconds.
Future<void> nextDrawnFrame() async {
  final scheduler = SchedulerBinding.instance;
  final lastFrameNumber = scheduler.platformDispatcher.frameData.frameNumber;
  final frameDrawn = Completer<void>();
  void checkDrawnFrames(List<FrameTiming> drawnFrames) {
    if (frameDrawn.isCompleted) return;
    if (drawnFrames.any((frame) => frame.frameNumber > lastFrameNumber)) {
      frameDrawn.complete();
    }
  }

  scheduler.addTimingsCallback(checkDrawnFrames);
  // Keep asking for frames. Without this, a still scene stops at one frame,
  // and Flutter can hold back its timing until the next one.
  final frameRequests = Ticker((_) {})..start();
  try {
    // Start the time limit at the first frame, because a tab in the background
    // has none until the visitor opens it.
    await scheduler.endOfFrame;
    await frameDrawn.future.timeout(_maxWait);
  } finally {
    frameRequests.dispose();
    scheduler.removeTimingsCallback(checkDrawnFrames);
  }
}

/// Much longer than a slow phone needs.
const _maxWait = Duration(seconds: 30);
