import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:spacetime_portfolio/telemetry/source_map_frames.dart';

void main() {
  const site = 'https://site.example';

  SentryEvent eventWithFrames(List<String> absPaths) => SentryEvent(
    exceptions: [
      SentryException(
        type: 'StateError',
        value: 'broken',
        stackTrace: SentryStackTrace(
          frames: [
            for (final absPath in absPaths)
              SentryStackFrame(
                absPath: absPath,
                fileName: Uri.parse(absPath).pathSegments.last,
              ),
          ],
        ),
      ),
    ],
  );

  List<String?> absPathsIn(SentryEvent event) => [
    for (final frame in event.exceptions!.single.stackTrace!.frames)
      frame.absPath,
  ];

  List<(String?, String?, String?)> imagesIn(SentryEvent event) => [
    for (final image in event.debugMeta?.images ?? const <DebugImage>[])
      (image.type, image.codeFile, image.debugId),
  ];

  test('names the stub as the file of WebAssembly frames', () {
    final event = SourceMapFrames(readDebugIdsByStack: () => {}).apply(
      eventWithFrames(['$site/main.dart.wasm', '$site/flutter.js']),
      Hint(),
    )!;
    expect(absPathsIn(event), ['$site/stub.dart.js', '$site/flutter.js']);
    expect(
      event.exceptions!.single.stackTrace!.frames.first.fileName,
      'stub.dart.js',
    );
  });

  test('names the stub for a WebAssembly file with a content hash', () {
    final event = SourceMapFrames(readDebugIdsByStack: () => {})
        .apply(eventWithFrames(['$site/main.dart.1a2b3c4d.wasm']), Hint())!;
    expect(absPathsIn(event), ['$site/stub.dart.js']);
  });

  test('adds the debug ID of each script that a frame names', () {
    final processor = SourceMapFrames(
      readDebugIdsByStack: () => {
        // Chrome, Firefox and Safari write stacks in their own ways.
        'Error\n    at $site/stub.dart.js:1:13': 'stub-id',
        '@$site/flutter.js:2:5\n': 'flutter-id',
        'code@$site/unused.js:3:1': 'unused-id',
      },
    );
    final event = processor.apply(
      eventWithFrames([
        '$site/main.dart.wasm',
        '$site/main.dart.wasm',
        '$site/flutter.js',
      ]),
      Hint(),
    )!;
    expect(imagesIn(event), [
      ('sourcemap', '$site/stub.dart.js', 'stub-id'),
      ('sourcemap', '$site/flutter.js', 'flutter-id'),
    ]);
  });

  test('adds no debug info when no script has an ID', () {
    final event = SourceMapFrames(readDebugIdsByStack: () => {})
        .apply(eventWithFrames(['$site/main.dart.wasm']), Hint())!;
    expect(event.debugMeta, isNull);
  });

  test('ignores a stack that names no script', () {
    final event = SourceMapFrames(
      readDebugIdsByStack: () => {'Error\n    at <anonymous>': 'lost-id'},
    ).apply(eventWithFrames(['$site/main.dart.wasm']), Hint())!;
    expect(event.debugMeta, isNull);
  });

  test("also maps a thread's frames", () {
    final event =
        SourceMapFrames(
          readDebugIdsByStack: () => {'at $site/stub.dart.js:1:1': 'stub-id'},
        ).apply(
          SentryEvent(
            threads: [
              SentryThread(
                stacktrace: SentryStackTrace(
                  frames: [SentryStackFrame(absPath: '$site/main.dart.wasm')],
                ),
              ),
            ],
          ),
          Hint(),
        )!;
    expect(
      event.threads!.single.stacktrace!.frames.single.absPath,
      '$site/stub.dart.js',
    );
    expect(imagesIn(event), [('sourcemap', '$site/stub.dart.js', 'stub-id')]);
  });

  test('keeps the event when the debug IDs cannot be read', () {
    final event = SourceMapFrames(
      readDebugIdsByStack: () => throw StateError('not a map'),
    ).apply(eventWithFrames(['$site/main.dart.wasm']), Hint());
    expect(absPathsIn(event!), ['$site/stub.dart.js']);
  });
}
