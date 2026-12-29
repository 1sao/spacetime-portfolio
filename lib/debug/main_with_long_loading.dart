import '../main.dart' as site;

const _waitSeconds = int.fromEnvironment(
  'LOADING_WAIT_SECONDS',
  defaultValue: 10,
);

/// Starts the site after a wait, to show the loading notice for longer:
/// ```sh
/// flutter run -d chrome --wasm --release --no-cross-origin-isolation \
///   -t lib/debug/main_with_long_loading.dart \
///   --dart-define=LOADING_WAIT_SECONDS=30
/// ```
Future<void> main() async {
  await Future<void>.delayed(const Duration(seconds: _waitSeconds));
  await site.main();
}
