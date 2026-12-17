import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/telemetry/analytics_event.dart';

void main() {
  test('each event has the name and properties that Umami shows', () {
    expect(
      {
        for (final event in [
          LinkOpened(Uri.parse('https://github.com/1sao')),
          const DemoUsed('loyalty', DemoAction.scroll),
          const SkyDragged(),
        ])
          event.name: event.properties,
      },
      {
        'link': {'url': 'https://github.com/1sao'},
        'mock': {'id': 'loyalty', 'action': 'scroll'},
        'drag': <String, Object>{},
      },
    );
  });
}
