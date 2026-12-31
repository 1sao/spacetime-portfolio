import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/playground/drop_schedule.dart';
import 'package:spacetime_portfolio/ui/reading/playground/tech_logos.dart';

void main() {
  test('each logo drops once, with a longer pause before each wave', () {
    final schedule = DropSchedule();
    final waiting = [...TechLogo.values];
    final dropTimes = <TechLogo, double>{};
    for (var time = 0.0; time < 20; time += 1 / 60) {
      final logo = schedule.next(1 / 60, waiting: waiting);
      if (logo == null) continue;
      waiting.remove(logo);
      dropTimes[logo] = time;
    }

    expect(dropTimes.keys, TechLogo.values);
    double pauseBefore(TechLogo logo) =>
        dropTimes[logo]! - dropTimes[TechLogo.values[logo.index - 1]]!;
    final (firstOfWave, others) = (<double>[], <double>[]);
    for (final logo in TechLogo.values.skip(1)) {
      final isFirstOfWave = logo.wave != TechLogo.values[logo.index - 1].wave;
      (isFirstOfWave ? firstOfWave : others).add(pauseBefore(logo));
    }
    expect(others, everyElement(lessThan(1)));
    expect(firstOfWave, everyElement(greaterThan(2)));
  });
}
