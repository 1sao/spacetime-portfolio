import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../content/content.dart';
import '../providers.dart';
import '../scene/frame_loop.dart';
import '../scene/framing/camera_settings_provider.dart';
import '../scene/framing/scroll_script_provider.dart';
import '../scene/page_scroll.dart';
import '../space/camera/camera_settings.dart';
import '../space/scroll/scroll_script.dart';
import '../viewport/window_size.dart';

/// Sliders for the camera settings of the station that the page shows.
class CameraSliders extends HookConsumerWidget {
  const CameraSliders({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOpen = useState(false);
    final settings = ref.watch(cameraSettingsProvider);
    final notifier = ref.read(cameraSettingsProvider.notifier);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            _TextAction(
              isOpen.value ? 'hide camera' : 'camera',
              onTap: () => isOpen.value = !isOpen.value,
            ),
            const Spacer(),
            if (settings.changed.isNotEmpty) ...[
              _TextAction('copy', onTap: () => _copy(context, settings.asText)),
              _TextAction('reset all', onTap: notifier.reset),
            ],
          ],
        ),
        if (isOpen.value) ...[
          const _CameraElevation(),
          for (final group in _useShownGroups(ref)) ...[
            Text(group.name, style: const TextStyle(color: Colors.amber)),
            for (final setting in CameraSetting.values)
              if (setting.group == group)
                _SettingSlider(
                  setting,
                  value: settings[setting],
                  onChanged: (value) => notifier.change(setting, value),
                ),
          ],
        ],
      ],
    );
  }
}

Future<void> _copy(BuildContext context, String text) async {
  final messenger = ScaffoldMessenger.of(context);
  debugPrint(text);
  var message = 'Copied the changed settings.';
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } on PlatformException {
    message = 'The browser blocked the copy. The settings are in its console.';
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// The elevation that the scene's camera has now, with its sway and its turn
/// toward the cursor.
class _CameraElevation extends HookConsumerWidget {
  const _CameraElevation();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frames = ref.watch(frameSnapshotListenableProvider);
    final elevation = useListenableSelector(
      frames,
      () => frames.value.camera.fromTarget.elevation.toStringAsFixed(2),
    );
    return Text('camera elevation now: $elevation rad');
  }
}

class _SettingSlider extends StatelessWidget {
  const _SettingSlider(
    this.setting, {
    required this.value,
    required this.onChanged,
  });

  final CameraSetting setting;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 84, child: Text(setting.label)),
      Expanded(
        child: SliderTheme(
          data: const SliderThemeData(
            trackHeight: 2,
            inactiveTrackColor: Colors.white30,
            thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: RoundSliderOverlayShape(overlayRadius: 12),
          ),
          child: Slider(
            value: value,
            min: setting.range.start,
            max: setting.range.end,
            onChanged: (value) =>
                onChanged(double.parse(value.toStringAsFixed(2))),
          ),
        ),
      ),
      _TextAction(
        value.toStringAsFixed(2),
        onTap: () => onChanged(setting.initial),
      ),
    ],
  );
}

class _TextAction extends StatelessWidget {
  const _TextAction(this.text, {required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const .symmetric(horizontal: 6, vertical: 4),
      child: Text(text),
    ),
  );
}

/// The groups that change the station that the page shows in this layout.
List<CameraSettingGroup> _useShownGroups(WidgetRef ref) {
  final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
  final script = ref.watch(scrollScriptProvider);
  final stationIndex = useListenableSelector(
    pageOffset,
    () => script.stationIndexAt(pageOffset.value),
  );
  final widthClass = ref.watch(
    windowSizeProvider.select((window) => window.widthClass),
  );
  if (stationIndex == ScrollScript.landingIndex) {
    return [
      .landing,
      switch (widthClass.landingNavigationOrientation) {
        .horizontal => .landingRow,
        .vertical => .landingColumn,
      },
    ];
  }
  final section = ref.watch(sectionsProvider)[stationIndex - 1];
  return [
    switch (section.id) {
      SectionId.about => .about,
      SectionId.work => .work,
      SectionId.personal => .personal,
      SectionId.contact => .contact,
      SectionId.credits => .credits,
    },
    switch (widthClass.sectionLayout) {
      .panel => .besidePanel,
      .cards => .betweenCards,
    },
  ];
}

extension on CameraSettings {
  String get asText => [
    for (final MapEntry(key: setting, :value) in changed.entries)
      '${setting.name}: $value (was ${setting.initial})',
  ].join('\n');
}
