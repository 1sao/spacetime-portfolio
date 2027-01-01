import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app_demo/has_been_seen.dart';
import '../portrait.dart';
import 'grabbable.dart';
import 'key_render_box.dart';
import 'logo_pile.dart';
import 'play_area.dart';
import 'tech_logos.dart';
import 'text_lines.dart';
import 'use_hole_position.dart';
import 'use_scroll_push.dart';

/// The logos of the technologies fall out from behind the portrait when the
/// visitor first sees the floor, and pile up there. The visitor can throw them,
/// and they bounce off the portrait and the text. A scroll makes them hop, and
/// the black hole pulls those that are near the panel's edge.
///
/// This widget reaches [heightBelowFloor] below the floor.
class LogoPileView extends HookConsumerWidget {
  const LogoPileView({
    super.key,
    required this.size,
    required this.floorGapWidth,
    required this.portrait,
    required this.textKey,
  });

  final Size size;
  final double floorGapWidth;

  /// Where the portrait lies, from the top left corner of this.
  final Rect portrait;

  /// The key of the widget that has the text.
  final GlobalKey textKey;

  // Large enough for logos to get stuck in the gaps of the floor. Smaller logos
  // would sink into the gaps.
  static const _logoHeight = 48.0;
  static const heightBelowFloor = _logoHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boxKey = useMemoized(GlobalKey.new);
    final floorKey = useMemoized(GlobalKey.new);
    final hasBeenSeen = useHasBeenSeen(floorKey);
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final textScaler = MediaQuery.textScalerOf(context);

    final pile = useMemoized(() => LogoPile(logoHeight: _logoHeight));
    useEffect(() => pile.dispose, const []);
    useEffect(
      () {
        // Wait for the layout of the text.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final box = boxKey.renderBox;
          final text = textKey.renderBox;
          if (box == null || text == null) return;
          pile.fit(
            PlayArea(
              size: Size(size.width, size.height - heightBelowFloor),
              floorGapWidth: floorGapWidth,
              textLines: text.textLinesIn(box),
              obstacleParts: Portrait.convexOutlineIn(portrait),
              dropPoint: portrait.center,
            ),
          );
          if (isMotionReduced) {
            pile.skipToRest();
          } else if (hasBeenSeen) {
            pile.start();
          }
        });
        return null;
      },
      [size, floorGapWidth, portrait, textScaler, hasBeenSeen, isMotionReduced],
    );
    useScrollPush(
      boxKey,
      isEnabled: hasBeenSeen && !isMotionReduced,
      onPush: pile.push,
    );
    useHolePosition(
      ref,
      boxKey,
      isEnabled: hasBeenSeen && !isMotionReduced,
      onMove: pile.updateHolePosition,
    );

    Offset inBox(Offset globalPosition) =>
        boxKey.renderBox!.globalToLocal(globalPosition);
    return Stack(
      children: [
        Positioned(
          key: floorKey,
          left: 0,
          right: 0,
          bottom: heightBelowFloor,
          height: _logoHeight,
          child: const SizedBox(),
        ),
        Flow(
          key: boxKey,
          clipBehavior: .none,
          delegate: _LogoPileDelegate(pile),
          children: [
            for (final logo in TechLogo.values)
              Grabbable(
                onGrab: (position) => pile.grab(logo, inBox(position)),
                onMove: (position) => pile.moveGrab(logo, inBox(position)),
                onRelease: () => pile.release(logo),
                child: TechLogoImage(logo, height: _logoHeight),
              ),
          ],
        ),
      ],
    );
  }
}

class _LogoPileDelegate extends FlowDelegate {
  _LogoPileDelegate(this.pile) : super(repaint: pile);

  final LogoPile pile;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  void paintChildren(FlowPaintingContext context) {
    for (final logo in TechLogo.values) {
      final pose = pile.poseOf(logo);
      if (pose == null) continue;
      final size = context.getChildSize(logo.index)!;
      context.paintChild(
        logo.index,
        transform: Matrix4.translationValues(pose.center.dx, pose.center.dy, 0)
          ..rotateZ(pose.angle)
          ..translateByDouble(-size.width / 2, -size.height / 2, 0, 1),
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPileDelegate oldDelegate) => pile != oldDelegate.pile;
}
