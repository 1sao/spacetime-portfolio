import 'cv.dart';

/// This version lets the app compile off the web, where the tests run. It
/// always fails, so the tests see the site without the CV.
Future<Cv> loadCv() async => throw Exception('The CV loads only on the web');
