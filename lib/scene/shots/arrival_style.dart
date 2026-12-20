import 'package:flutter_riverpod/flutter_riverpod.dart';

final arrivalStyleProvider =
    NotifierProvider<ArrivalStyleNotifier, ArrivalStyle>(
      ArrivalStyleNotifier.new,
    );

/// The camera move with which the scene arrives at the Landing. The debug
/// panel and `--dart-define=ARRIVAL=<name>` choose it.
enum ArrivalStyle { swingIn, dollyZoom, reverseDollyZoom, tiltDown }

class ArrivalStyleNotifier extends Notifier<ArrivalStyle> {
  @override
  ArrivalStyle build() =>
      ArrivalStyle.values.asNameMap()[const String.fromEnvironment(
        'ARRIVAL',
      )] ??
      ArrivalStyle.reverseDollyZoom;

  set style(ArrivalStyle style) => state = style;
}
