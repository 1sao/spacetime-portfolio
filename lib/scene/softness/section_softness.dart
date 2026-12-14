import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/scene_softness.dart';

final sectionSoftnessProvider = Provider<ValueNotifier<SceneSoftness>>((ref) {
  final softness = ValueNotifier(
    const bool.fromEnvironment('SOFT_SECTIONS') ||
            Uri.base.queryParameters['place'] == 'sections'
        ? SceneSoftness.soft
        : SceneSoftness.sharp,
  );
  ref.onDispose(softness.dispose);
  return softness;
});
