import 'package:material_ui/material_ui.dart';

enum TechLogo {
  android(.main, 'android', Size(152, 89)),
  jetpackCompose(.main, 'jetpack_compose', Size(338, 360)),
  kotlinMultiplatform(.main, 'kotlin_multiplatform', Size(48, 48)),
  flutter(.main, 'flutter', Size(300, 371.43)),
  swift(.extra, 'swift', Size(106, 106)),
  dart(.extra, 'dart', Size(500, 500)),
  gradle(.extra, 'gradle', Size(341, 250)),
  git(.last, 'git', Size(78, 78));

  const TechLogo(this.wave, this.fileName, this.artSize);

  final LogoWave wave;
  final String fileName;

  /// The logo's size in its official SVG file, without the empty space around
  /// it.
  final Size artSize;
}

/// The logos of one wave fall shortly after each other. A longer pause follows.
enum LogoWave { main, extra, last }

class TechLogoImage extends StatelessWidget {
  const TechLogoImage(this.logo, {super.key, required this.height});

  final TechLogo logo;
  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'images/tech_logos/${logo.fileName}.webp',
    width: height * logo.artSize.aspectRatio,
    height: height,
    filterQuality: .medium,
    // Smooth the image's own edges. Without this, a logo with a straight side
    // there, such as Android's, looks jagged when it is turned.
    isAntiAlias: true,
    excludeFromSemantics: true,
  );
}
