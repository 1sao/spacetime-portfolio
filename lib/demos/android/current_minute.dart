import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';

/// The visitor's time. The widget rebuilds at the start of each minute.
DateTime useCurrentMinute() {
  final time = useState(DateTime.now());
  useEffect(() {
    final nextMinuteTimer = Timer(
      time.value.untilNextMinute,
      () => time.value = DateTime.now(),
    );
    return nextMinuteTimer.cancel;
  }, [time.value]);
  return time.value;
}

extension on DateTime {
  Duration get untilNextMinute =>
      const Duration(minutes: 1) -
      Duration(
        seconds: second,
        milliseconds: millisecond,
        microseconds: microsecond,
      );
}
