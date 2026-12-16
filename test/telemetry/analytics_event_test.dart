import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/content/content.dart';
import 'package:spacetime_portfolio/telemetry/analytics_event.dart';

void main() {
  test('each event has the name and properties that Umami shows', () {
    expect(
      {
        for (final event in [
          const PartSeen(SectionPart(SectionId.work)),
          const PartTime(
            SectionPart(SectionId.work),
            Duration(milliseconds: 2499),
          ),
        ])
          event.name: event.properties,
      },
      {
        'section': {'id': 'work'},
        'section-time': {'id': 'work', 'seconds': 2},
      },
    );
  });
}
