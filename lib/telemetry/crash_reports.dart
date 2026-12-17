/// This version lets the app compile off the web, where the tests run. It
/// runs the app without crash reports.
Future<void> runWithCrashReports(void Function() runApp) async => runApp();
