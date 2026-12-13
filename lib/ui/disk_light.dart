import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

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
    // Place the scene's points by their positions in the window, because the
    // scene fills the window from its top left.
    final sceneOrigin = offset - localToGlobal(Offset.zero);
    final canvas = context.canvas
      ..save()
      ..clipRRect(_borderRadius.toRRect(offset & size));
    frame.paintLight(
      canvas,
      sceneOrigin: sceneOrigin,
      opacity: 1 - (outgoing?.opacity ?? 0),
    );
    outgoing?.frame.paintLight(
      canvas,
      sceneOrigin: sceneOrigin,
      opacity: outgoing.opacity,
    );
    canvas.restore();
  }
}

extension on FrameSnapshot {
  void paintLight(
    Canvas canvas, {
    required Offset sceneOrigin,
    required double opacity,
  }) {
    if (opacity == 0) return;
    final hole = camera.project(Vector3.zero(), screen);
    if (hole == null) return;
    final center = sceneOrigin + Offset(hole.x, hole.y);
    final falloffRadius =
        _falloffOverShadowRadius *
        camera.projectedRadius(Vector3.zero(), holeShadowRadius);
    final reach = _falloffSteps.last * falloffRadius;
    canvas.drawCircle(
      center,
      reach,
      Paint()
        ..shader = RadialGradient(
          colors: [
            for (final step in _falloffSteps)
              _lightColor.withValues(
                alpha: opacity * _maxAlpha * _falloffAt(step),
              ),
          ],
          stops: [for (final step in _falloffSteps) step / _falloffSteps.last],
        ).createShader(Rect.fromCircle(center: center, radius: reach)),
    );
  }
}

/// How bright the light is at [step] falloff radii from the hole: 1 / (1 +
/// step²), less that value at the last step, so that the light ends at 0.
double _falloffAt(double step) {
  double curve(double t) => 1 / (1 + t * t);
  return curve(step) - curve(_falloffSteps.last);
}

const _falloffSteps = <double>[0, 0.5, 1, 2, 3, 5, 8];

/// The falloff radius over the hole's shadow radius, both on the screen.
const _falloffOverShadowRadius = 0.6;

/// At this alpha, body text on the brightest enamel keeps a contrast above
/// 10:1.
const _maxAlpha = 0.1;

const _lightColor = Color(0xFFFFBE96);
