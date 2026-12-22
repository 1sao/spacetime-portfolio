import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/utils/still_value.dart';

void main() {
  const settleTime = Duration(milliseconds: 800);
  const justBefore = Duration(milliseconds: 799);
  const justAfter = Duration(milliseconds: 1);

  testWidgets('turns true once the source is still for the duration', (
    tester,
  ) async {
    final source = ValueNotifier(0);
    final isStill = source.stillFor(settleTime);
    addTearDown(isStill.dispose);
    expect(isStill.value, isFalse);

    await tester.pump(justBefore);
    expect(isStill.value, isFalse);
    await tester.pump(justAfter);
    expect(isStill.value, isTrue);
  });

  testWidgets('turns false at once when the source changes', (tester) async {
    final source = ValueNotifier(0);
    final isStill = source.stillFor(settleTime);
    addTearDown(isStill.dispose);
    await tester.pump(settleTime);
    var notifications = 0;
    isStill.addListener(() => notifications++);

    source.value = 1;
    expect(isStill.value, isFalse);
    expect(notifications, 1);
  });

  testWidgets('waits the full duration again after each change', (
    tester,
  ) async {
    final source = ValueNotifier(0);
    final isStill = source.stillFor(settleTime);
    addTearDown(isStill.dispose);

    await tester.pump(justBefore);
    source.value = 1;
    await tester.pump(justBefore);
    expect(isStill.value, isFalse);
    await tester.pump(justAfter);
    expect(isStill.value, isTrue);
  });

  testWidgets('notifies only when it changes', (tester) async {
    final source = ValueNotifier(0);
    final isStill = source.stillFor(settleTime);
    addTearDown(isStill.dispose);
    var notifications = 0;
    isStill.addListener(() => notifications++);

    source.value = 1;
    source.value = 2;
    expect(notifications, 0);
    await tester.pump(settleTime);
    expect(notifications, 1);
  });

  testWidgets('stops listening and waiting once disposed', (tester) async {
    final source = ValueNotifier(0);
    source.stillFor(settleTime).dispose();

    // A pending timer would fail the test, and a listener would throw on
    // the disposed value.
    source.value = 1;
    await tester.pump(settleTime);
  });
}
