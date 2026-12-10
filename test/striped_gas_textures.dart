import 'dart:ui';

import 'package:spacetime_portfolio/scene/render/bodies/gas_textures.dart';
import 'package:spacetime_portfolio/space/system/turbulence.dart';

/// Gas that is dark on half of the planet and bright on the other half, and
/// that flows all in one direction, for [flow]. The other flow is black.
GasTextures stripedGasTextures(GasFlow flow) {
  final striped = GasFlowTextures(
    pattern: _halfWhiteImage(),
    velocity: _whiteImage(),
  );
  final black = GasFlowTextures(
    pattern: _blackImage(),
    velocity: _blackImage(),
  );
  return switch (flow) {
    GasFlow.streaks => GasTextures(streaks: striped, vortices: black),
    GasFlow.vortices => GasTextures(streaks: black, vortices: striped),
  };
}

Image _blackImage() => _imageWithWhite(Rect.zero);

Image _halfWhiteImage() => _imageWithWhite(const Rect.fromLTWH(0, 0, 32, 32));

Image _whiteImage() => _imageWithWhite(const Rect.fromLTWH(0, 0, 64, 32));

Image _imageWithWhite(Rect white) {
  final recorder = PictureRecorder();
  Canvas(recorder)
    ..drawColor(const Color(0xFF000000), BlendMode.src)
    ..drawRect(white, Paint()..color = const Color(0xFFFFFFFF));
  final picture = recorder.endRecording();
  final image = picture.toImageSync(64, 32);
  picture.dispose();
  return image;
}
