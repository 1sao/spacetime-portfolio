import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'current_minute.dart';

/// The visitor's time without AM or PM, as Android's clocks show it.
class AndroidClock extends HookWidget {
  const AndroidClock({super.key, required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(useCurrentMinute());
    final localizations = MaterialLocalizations.of(context);
    return Text(
      '${localizations.formatHour(time)}:${localizations.formatMinute(time)}',
      style: style,
    );
  }
}
