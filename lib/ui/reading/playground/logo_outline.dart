import 'dart:math' as math;

import 'tech_logos.dart';

extension LogoOutline on TechLogo {
  /// The logo's outline, in the units of [artSize]. The physics engine takes
  /// only convex polygons with at most 8 corners.
  List<List<(double, double)>> get convexParts => switch (this) {
    .android => [
      [
        for (var corner = 0; corner < 8; corner++)
          (
            76 - 75.5 * math.cos(math.pi * corner / 7),
            88.5 - 68.5 * math.sin(math.pi * corner / 7),
          ),
      ],
      for (final (double x, double side) in [(0, 1), (152, -1)])
        [
          (x + side * 23, 9),
          (x + side * 29.5, 0.5),
          (x + side * 36, 5),
          (x + side * 48, 26),
          (x + side * 36, 33),
        ],
    ],
    .jetpackCompose => const [
      [
        (155, 4),
        (183, 4),
        (338, 88),
        (338, 272),
        (183, 356),
        (155, 356),
        (0, 272),
        (0, 88),
      ],
    ],
    .kotlinMultiplatform => const [
      [(0, 0), (48, 0), (24, 24), (0, 24)],
      [(0, 24), (24, 24), (48, 48), (0, 48)],
    ],
    .flutter => const [
      [(185.72, 0), (300, 0), (57.15, 242.87), (0, 185.72)],
      [(185.72, 171.43), (300, 171.43), (200, 271.43), (85.71, 271.43)],
      [(85.71, 271.43), (200, 271.43), (300, 371.43), (185.72, 371.43)],
    ],
    .git => const [
      [
        (36, 1),
        (42, 1),
        (77, 36),
        (77, 42),
        (42, 77),
        (36, 77),
        (1, 42),
        (1, 36),
      ],
    ],
    .swift => const [
      [
        (14, 0),
        (92, 0),
        (106, 14),
        (106, 92),
        (92, 106),
        (14, 106),
        (0, 92),
        (0, 14),
      ],
    ],
    .dart => const [
      [
        (0, 283),
        (85, 85),
        (250, 2),
        (295, 4),
        (500, 207),
        (500, 411),
        (115, 411),
      ],
      [(115, 411), (411, 411), (411, 500), (204, 500)],
    ],
    .gradle => const [
      [
        (0, 250),
        (4, 175),
        (36, 105),
        (62, 62),
        (110, 43),
        (165, 41),
        (245, 75),
        (245, 250),
      ],
      [(245, 75), (300, 83), (300, 145), (262, 190), (245, 250)],
      [
        (246, 17),
        (281, 0),
        (318, 14),
        (341, 55),
        (335, 95),
        (300, 150),
        (262, 82),
      ],
    ],
  };
}
