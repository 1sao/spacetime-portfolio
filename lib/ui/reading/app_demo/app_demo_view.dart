import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../demos/app_demo.dart';
import '../../../demos/demo_moment.dart';
import '../../../demos/device_kind.dart';
import '../../../demos/loyalty/loyalty_demo.dart';
import '../../../viewport/window_size.dart';
import '../../colors.dart';
import '../../previews.dart';
import '../../spacing.dart';
import '../../type.dart';
import 'demo_hint.dart';
import 'demo_placement.dart';
import 'device_fit.dart';
import 'device_frame.dart';
import 'device_lean.dart';
import 'drag_hand_over.dart';
import 'late_build.dart';
import 'wheel_latch.dart';

/// Shows [demo] on the reading screen: its device, its note and the hint.
class AppDemoView extends HookConsumerWidget {
  const AppDemoView({super.key, required this.demo});

  final AppDemo<DemoMoment> demo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final momentController = useMemoized(demo.createMomentController, [demo]);
    useEffect(() => momentController.dispose, [momentController]);
    final widthClass = ref.watch(
      windowSizeProvider.select((window) => window.widthClass),
    );
    final isInteractive =
        demo.isInteractive && demo.device.isUsableAt(widthClass);
    final pose = DevicePose.of(DemoPlacement.of(widthClass, demo.device));
    final lineStyle = context.type.entryDetails.copyWith(
      color: SiteColors.fadedPrint,
    );
    final screen = LateBuild(
      builder: (_) => demo.buildScreen(momentController),
    );
    final deviceKey = useMemoized(GlobalKey.new);
    final lean = useDeviceLean(ref, deviceKey: deviceKey);

    return SelectionContainer.disabled(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = demo.device.fittedScale(
            widthClass: widthClass,
            pose: pose,
            maxWidth: constraints.maxWidth,
          );
          final deviceSize = DeviceFrame.sizeOf(demo.device, pose) * scale;
          return SizedBox(
            width: deviceSize.width,
            child: Column(
              mainAxisSize: .min,
              spacing: SiteSpacing.sm,
              children: [
                Semantics(
                  label: demo.semanticLabel,
                  image: true,
                  excludeSemantics: true,
                  // Keep keyboard focus out of the app: its buttons lead
                  // nowhere.
                  child: ExcludeFocus(
                    child: SizedBox.fromSize(
                      key: deviceKey,
                      size: deviceSize,
                      child: FittedBox(
                        child: ValueListenableBuilder(
                          valueListenable: lean,
                          builder: (_, lean, screen) => DeviceFrame(
                            device: demo.device,
                            pose: pose,
                            lean: lean,
                            screen: screen!,
                          ),
                          child: isInteractive
                              ? WheelLatch(
                                  child: DragHandOver(
                                    deviceScale: scale,
                                    child: DemoUseListener(child: screen),
                                  ),
                                )
                              : IgnorePointer(child: screen),
                        ),
                      ),
                    ),
                  ),
                ),
                // Turn the note and the hint about the device's middle, so
                // that they lie in the device's plane.
                ValueListenableBuilder(
                  valueListenable: lean,
                  builder: (_, lean, lines) => Transform(
                    alignment: .topCenter,
                    origin: Offset(
                      0,
                      -(SiteSpacing.sm + deviceSize.height / 2),
                    ),
                    transform: pose.transform(scale: scale, lean: lean),
                    child: lines,
                  ),
                  child: Column(
                    children: [
                      Text(demo.note, textAlign: .center, style: lineStyle),
                      if (isInteractive) DemoHint(style: lineStyle),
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
Widget appDemoViewPreview() =>
    const SizedBox(height: 680, child: AppDemoView(demo: LoyaltyDemo()));
