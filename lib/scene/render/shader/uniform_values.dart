import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

import '../../../space/rgb.dart';

typedef Vec4 = (double, double, double, double);

extension RgbVec4 on Rgb {
  Vec4 withW(double w) => (red, green, blue, w);
}

extension Vec3Values on UniformVec3Slot {
  void setVector(Vector3 vector) => set(vector.x, vector.y, vector.z);

  void setColor(Color color) => set(color.r, color.g, color.b);

  void setRgb(Rgb color) => set(color.red, color.green, color.blue);
}

extension Vec4Values on UniformVec4Slot {
  void setVec4(Vec4 value) {
    final (x, y, z, w) = value;
    set(x, y, z, w);
  }

  /// Sets [sphere] as the shader reads it: its center in xyz and its radius
  /// in w.
  void setSphere(Sphere sphere) {
    final center = sphere.center;
    set(center.x, center.y, center.z, sphere.radius);
  }
}
