import 'package:forge2d/forge2d.dart';

/// Makes a logo hop when another one falls on it. Without this, a logo on the
/// floor hardly moves, because the floor takes the whole hit.
class LogoHop extends ContactListener {
  /// The part of the hit that throws the lower logo up.
  static const _strength = 0.3;

  @override
  void postSolve(Contact contact, ContactImpulse impulse) {
    if (!contact.isBetweenLogos || !contact.isHit) return;
    final downwardHit = contact.velocityConstraint.normal.y * impulse.total;
    final lowerLogo = downwardHit > 0 ? contact.bodyB : contact.bodyA;
    lowerLogo.applyLinearImpulse(Vector2(0, -downwardHit.abs() * _strength));
  }
}

extension on Contact {
  bool get isBetweenLogos =>
      bodyA.bodyType == .dynamic && bodyB.bodyType == .dynamic;

  /// Whether the logos hit each other in this step, fast enough to bounce.
  /// Logos that lie on each other also touch, but do not bounce.
  bool get isHit => velocityConstraint.points
      .take(velocityConstraint.pointCount)
      .any((point) => point.velocityBias > 0);
}

extension on ContactImpulse {
  double get total =>
      normalImpulses.take(count).fold(0, (sum, impulse) => sum + impulse);
}
