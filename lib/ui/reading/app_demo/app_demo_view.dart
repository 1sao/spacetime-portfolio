import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../demos/app_demo.dart';
import '../../../demos/device_kind.dart';
import '../../../demos/loyalty/loyalty_demo.dart';
import '../../../viewport/window_size.dart';
import '../../colors.dart';
import '../../previews.dart';
import '../../spacing.dart';
import '../../type.dart';
import 'demo_placement.dart';
import 'demo_use_listener.dart';
import 'device_fit.dart';
import 'device_frame.dart';
import 'drag_hand_over.dart';
import 'has_been_seen.dart';
import 'late_build.dart';
import 'wheel_latch.dart';

class AppDemoView extends HookConsumerWidget {
  const AppDemoView({super.key, required this.demo, required this.placement});

  final AppDemo demo;
  final DemoPlacement placement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final widthClass = ref.watch(
      windowSizeProvider.select((window) => window.widthClass),
    );
    final isInteractive =
        demo.isInteractive && demo.device.isUsableAt(widthClass);
    final pose = DevicePose.of(placement);
    final screenSize = ref.watch(windowSizeProvider.select(demo.screenSizeFor));
    final frameSize = DeviceFrame.sizeOf(demo.device, pose, screenSize);
    final deviceKey = useMemoized(GlobalKey.new);
    final hasBeenSeen = useHasBeenSeen(deviceKey);
    final screen = LateBuild(
      builder: (_) => demo.buildScreen(hasBeenSeen: hasBeenSeen),
    );

    return SelectionContainer.disabled(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = demo.device.fittedScale(
            widthClass: widthClass,
            frameWidth: frameSize.width,
            maxWidth: constraints.maxWidth,
          );
          final deviceSize = frameSize * scale;
          return SizedBox(
            width: deviceSize.width,
            child: Column(
              mainAxisSize: .min,
              spacing: SiteSpacing.sm,
              children: [
                Semantics(
                  key: deviceKey,
                  label: demo.semanticLabel,
                  image: true,
                  excludeSemantics: true,
                  // Keep keyboard focus out of the app: its buttons change
                  // nothing outside it.
                  child: ExcludeFocus(
                    child: SizedBox.fromSize(
                      size: deviceSize,
                      child: FittedBox(
                        child: DeviceFrame(
                          device: demo.device,
                          pose: pose,
                          screenSize: screenSize,
                          screen: isInteractive
                              ? WheelLatch(
                                  child: DragHandOver(
                                    deviceScale: scale,
                                    child: DemoUseListener(
                                      demoId: demo.id,
                                      child: screen,
                                    ),
                                  ),
                                )
                              : IgnorePointer(child: screen),
                        ),
                      ),
                    ),
                  ),
                ),
                // Turn the control and the note with the device, so that all
                // three lie in one plane.
                if (demo.control != null || demo.note != null)
                  Transform(
                    // Draw the text in a layer, then turn the layer. Without
                    // this, text in perspective needs its own GPU program, and
                    // the page freezes while that program compiles.
                    filterQuality: .medium,
                    alignment: .topCenter,
                    origin: Offset(
                      0,
                      -(SiteSpacing.sm + deviceSize.height / 2),
                    ),
                    transform: pose.transform(scale: scale),
                    child: Column(
                      spacing: SiteSpacing.sm,
                      children: [
                        ?demo.control,
                        if (demo.note case final note?)
                          Text(
                            note,
                            textAlign: .center,
                            style: context.type.entryDetails.copyWith(
                              color: SiteColors.fadedPrint,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

extension on DeviceKind {
  /// Whether the visitor can tap and scroll an app on this device in a
  /// window of [widthClass]. A tablet in a phone's window is too small.
  bool isUsableAt(WidthClass widthClass) =>
      !(this == .tablet && widthClass == .compact);
}

// Give the preview a fixed height. A LayoutBuilder has no intrinsic size, so
// without this the previewer gives the view half of its window's height.
@ReadingPreview('AppDemoView')
Widget appDemoViewPreview() => const SizedBox(
  height: 680,
  child: AppDemoView(demo: LoyaltyDemo(), placement: .aboveText),
);
