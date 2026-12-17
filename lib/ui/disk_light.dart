import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/frame_loop.dart';
import '../space/frame_snapshot.dart';
import '../space/system/system.dart';

/// The soft warm light that the hole's disk casts on an enamel surface,
/// brightest toward the hole. It fills its box, clipped to [borderRadius].
class DiskLight extends ConsumerWidget {
  const DiskLight({super.key, required this.borderRadius});

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RepaintBoundary(
    child: _DiskLightBox(
      frame: ref.watch(frameSnapshotListenableProvider),
      borderRadius: borderRadius,
    ),
  );
}

class _DiskLightBox extends LeafRenderObjectWidget {
  const _DiskLightBox({required this.frame, required this.borderRadius});

  final ValueListenable<FrameSnapshot> frame;
  final BorderRadius borderRadius;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDiskLight(frame, borderRadius);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderDiskLight)
        ..frame = frame
        ..borderRadius = borderRadius;
}

class _RenderDiskLight extends RenderBox {
  _RenderDiskLight(this._frame, this._borderRadius);

  ValueListenable<FrameSnapshot> _frame;
  BorderRadius _borderRadius;

  set frame(ValueListenable<FrameSnapshot> frame) {
    if (frame == _frame) return;
    if (attached) {
      _frame.removeListener(markNeedsPaint);
      frame.addListener(markNeedsPaint);
    }
    _frame = frame;
    markNeedsPaint();
  }

  set borderRadius(BorderRadius borderRadius) {
    if (borderRadius == _borderRadius) return;
    _borderRadius = borderRadius;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frame.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _frame.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final frame = _frame.value;
    final outgoing = frame.outgoingFrame;
    // Find the window's top left on this canvas, because the scene starts
    // there. Without this, the light moves with the page, away from the hole.
    final sceneOrigin = offset - localToGlobal(.zero);
    final surface = offset & size;
    final canvas = context.canvas
      ..save()
      ..clipRRect(_borderRadius.toRRect(surface));
    frame.paintLight(
      canvas,
      surface: surface,
      sceneOrigin: sceneOrigin,
      opacity: 1 - (outgoing?.opacity ?? 0),
    );
    outgoing?.frame.paintLight(
      canvas,
      surface: surface,
      sceneOrigin: sceneOrigin,
      opacity: outgoing.opacity,
    );
    canvas.restore();
  }
}

extension on FrameSnapshot {
  void paintLight(
    Canvas canvas, {
    required Rect surface,
    required Offset sceneOrigin,
    required double opacity,
  }) {
    if (opacity == 0) return;
    final hole = camera.project(.zero(), screen);
    if (hole == null) return;
    final falloffRadius =
        _falloffRadiusInShadowRadii *
        camera.projectedRadius(.zero(), holeShadowRadius);
    final lightBounds = Rect.fromCircle(
      center: sceneOrigin + Offset(hole.x, hole.y),
      radius: _falloffSteps.last * falloffRadius,
    );
    if (!lightBounds.overlaps(surface)) return;
    canvas.drawOval(
      lightBounds,
      Paint()
        ..shader = RadialGradient(
          colors: [
            for (final step in _falloffSteps)
              _lightColor.withValues(
                alpha: opacity * _maxAlpha * step.brightness,
              ),
          ],
          stops: _falloffStops,
        ).createShader(lightBounds),
    );
  }
}

extension on double {
  /// The light's brightness at this many falloff radii from the hole.
  double get brightness {
    double curve(double step) => 1 / (1 + step * step);
    // Subtract the value at the last step. Without this, the light ends in a
    // visible edge.
    return curve(this) - curve(_falloffSteps.last);
  }
}

const _falloffSteps = <double>[0, 0.5, 1, 2, 3, 5, 8];
final _falloffStops = [
  for (final step in _falloffSteps) step / _falloffSteps.last,
];

/// At this distance from the hole's center, the light is about half as bright
/// as at the center.
const _falloffRadiusInShadowRadii = 0.6;

/// Above this alpha, body text where the light is strongest would have a
/// contrast below 10:1.
const _maxAlpha = 0.1;

const _lightColor = Color(0xFFFFBE96);
