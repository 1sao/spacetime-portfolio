import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/playground/scroll_push.dart';

void main() {
  test('a slow scroll down pushes down at its start, not at all while it is '
      'steady, and up by as much at its end', () {
    final scrollPush = ScrollPush(startOffset: 1000);
    var offset = 1000.0;
    double pushesIn({required double seconds, required double scrollSpeed}) {
      var sum = 0.0;
      for (var time = 0.0; time < seconds; time += 1 / 60) {
        offset += scrollSpeed / 60;
        sum += scrollPush.next(scrollOffset: offset, seconds: 1 / 60);
      }
      return sum;
    }

    final start = pushesIn(seconds: 1, scrollSpeed: 100);
    expect(start, greaterThan(10));
    expect(pushesIn(seconds: 1, scrollSpeed: 100), closeTo(0, 0.1));
    expect(scrollPush.isOver, isFalse);
    expect(pushesIn(seconds: 1, scrollSpeed: 0), closeTo(-start, 0.1));
    expect(scrollPush.isOver, isTrue);
  });
}
