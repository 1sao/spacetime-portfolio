import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/camera/camera_settings.dart';

final cameraSettingsProvider =
    NotifierProvider<CameraSettingsNotifier, CameraSettings>(
      CameraSettingsNotifier.new,
    );

/// The debug panel's sliders change the settings.
class CameraSettingsNotifier extends Notifier<CameraSettings> {
  @override
  CameraSettings build() => const CameraSettings();

  void change(CameraSetting setting, double value) =>
      state = state.copyWith(setting, value);

  void reset() => state = const CameraSettings();
}
