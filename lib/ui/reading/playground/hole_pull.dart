import 'dart:math' as math;

import 'package:forge2d/forge2d.dart';

const _pullAtEdge = 6.0;

/// How the black hole speeds up a logo, in logo heights per second squared. The
/// pull is noticeable only near the edge of the play area next to the hole.
///
/// The vector [toHole] goes from the logo to the hole, and [edgeToHole] is the
/// distance from that edge to the hole. Both are in logo heights.
Vector2 holePull(Vector2 toHole, {required double edgeToHole}) {
  final isHoleBesideArea = edgeToHole > 0;
  if (!isHoleBesideArea) return Vector2.zero();
  return toHole.normalized() *
      (_pullAtEdge * math.pow(edgeToHole / toHole.length, 4));
}
