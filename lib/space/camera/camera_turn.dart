/// A turn of a camera about its target, in rad.
class CameraTurn {
  const CameraTurn({required this.azimuth, required this.elevation});

  static const none = CameraTurn(azimuth: 0, elevation: 0);

  final double azimuth;
  final double elevation;

  CameraTurn operator *(double factor) =>
      CameraTurn(azimuth: azimuth * factor, elevation: elevation * factor);

  @override
  bool operator ==(Object other) =>
      other is CameraTurn &&
      other.azimuth == azimuth &&
      other.elevation == elevation;

  @override
  int get hashCode => Object.hash(azimuth, elevation);
}
