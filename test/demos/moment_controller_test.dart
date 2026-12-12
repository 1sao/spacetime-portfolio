import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/demos/demo_moment.dart';
import 'package:spacetime_portfolio/demos/moment_controller.dart';

void main() {
  test('a moment asked for while another plays does not play', () async {
    final controller = MomentController<_Moment>();
    addTearDown(controller.dispose);
    final played = <_Moment>[];
    final firstEnd = Completer<void>();
    controller.attach((moment) {
      played.add(moment);
      return firstEnd.future;
    });

    final first = controller.play(_Moment.first);
    await controller.play(_Moment.second);
    firstEnd.complete();
    await first;

    expect(played, [_Moment.first]);
    expect(controller.playingMoment.value, isNull);
  });
}

enum _Moment implements DemoMoment {
  first,
  second;

  @override
  String get label => name;
}
