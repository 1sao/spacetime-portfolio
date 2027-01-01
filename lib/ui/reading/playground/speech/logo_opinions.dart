import '../tech_logos.dart';

extension LogoOpinions on TechLogo {
  String get opinion => switch (this) {
    .android =>
      'I like the openness of Android’s ecosystem and the freedom it '
          'provides. In comparison with iOS, that is.',
    .jetpackCompose =>
      'Compose is the most fun UI framework: it has reasonable defaults for '
          'everything, but leaves you free to customize its internals and '
          'shoot yourself in the foot.',
    .kotlinMultiplatform =>
      'Kotlin Multiplatform is the best iteration of “Write once, run '
          'anywhere” I’ve seen so far. Good Kotlin code reads like poetry.',
    .flutter => 'Flutter is... its logo is a nice shade of blue, I guess?',
    .swift =>
      'Swift’s concurrency model is very interesting: it catches data races '
          'at compile time!',
    .dart =>
      'I like how Dart insists it’s its own language while copying all of '
          'Kotlin’s homework, just a year or two late.',
    .gradle =>
      'I like how much Gradle lets you cut build time and app size, if you '
          'put your mind to it.',
    .git => 'Without Git, we would still be writing code on clay tablets.',
  };

  bool get isFavorite => switch (this) {
    .jetpackCompose || .kotlinMultiplatform => true,
    .android || .flutter || .swift || .dart || .gradle || .git => false,
  };
}
