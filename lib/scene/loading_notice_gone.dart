import 'package:flutter_riverpod/flutter_riverpod.dart';

final isLoadingNoticeGoneProvider =
    NotifierProvider<LoadingNoticeGoneNotifier, bool>(
      LoadingNoticeGoneNotifier.new,
    );

/// Whether the host page's loading notice has left, so that the camera
/// can start its arrival.
class LoadingNoticeGoneNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markGone() => state = true;
}
