import 'package:hooks_riverpod/hooks_riverpod.dart';

final hasVisitorUsedDemoProvider = NotifierProvider<DemoUseNotifier, bool>(
  DemoUseNotifier.new,
);

class DemoUseNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void noteUse() => state = true;
}
