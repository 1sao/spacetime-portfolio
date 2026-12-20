import 'dart:async';

/// This version lets the app compile off the web, where the tests run.
/// There is no loading notice there, so it is gone at once. Call
/// [onRemoved] later, as the web does, and not while a widget builds.
void removeLoadingNotice({void Function()? onRemoved}) {
  if (onRemoved != null) scheduleMicrotask(onRemoved);
}
