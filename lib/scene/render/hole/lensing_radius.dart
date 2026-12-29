import '../../../space/system/system.dart';

/// The radius of the lensing sphere that the scene is drawn with, in world
/// units: [holeLensingRadius], or the `lensing` value of the URL's query,
/// such as `?lensing=6`, to see and measure another radius.
///
/// Keep the camera and the bodies outside the sphere. The shader bends nothing
/// for a camera inside it, and does not draw the part of a body that is inside
/// it.
final double lensingRadius =
    double.tryParse(Uri.base.queryParameters['lensing'] ?? '') ??
    holeLensingRadius;
