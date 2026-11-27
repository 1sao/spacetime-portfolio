import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

extension RefValueListenable on Ref {
  /// [provider]'s value as a listenable, for code outside Riverpod. It is
  /// disposed with this provider.
  ValueListenable<T> valueListenable<T>(ProviderListenable<T> provider) {
    final notifier = ValueNotifier(read(provider));
    listen(provider, (_, value) => notifier.value = value);
    onDispose(notifier.dispose);
    return notifier;
  }
}
