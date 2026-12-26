import 'package:sentry_flutter/sentry_flutter.dart';

/// Lets Sentry find the source maps of the site's code, in the WebAssembly
/// build and its JavaScript fallback.
///
/// Workaround: Sentry reads source maps only for JavaScript files, not for
/// `main.dart.wasm`. `web/stub.dart.js` is an empty script whose source map
/// is the WebAssembly build's map. So name the stub as the file of each
/// WebAssembly frame, and Sentry uses that map. It is the method of
/// <https://github.com/buenaflor/flutter_web_wasm_symbolication>. Inlined
/// functions get no frames of their own.
///
/// The build puts a debug ID in each script that has a source map. When the
/// script runs, it adds its ID to `globalThis._sentryDebugIds`, keyed by a
/// stack trace from inside the script. Sentry's browser SDK would send
/// these IDs, but the site does not load it, so add them to the event here.
class SourceMapFrames implements EventProcessor {
  SourceMapFrames({required this.readDebugIdsByStack});

  /// Reads `globalThis._sentryDebugIds`. Scripts add to it as they load.
  final Map<String, String> Function() readDebugIdsByStack;

  /// The site's build adds a content hash to the name.
  static final _wasmFile = RegExp(r'main\.dart(\.[0-9a-f]{8})?\.wasm');
  static const _wasmStubFile = 'stub.dart.js';

  @override
  SentryEvent? apply(SentryEvent event, Hint hint) {
    final frames = [
      for (final exception in event.exceptions ?? const <SentryException>[])
        ...?exception.stackTrace?.frames,
      for (final thread in event.threads ?? const <SentryThread>[])
        ...?thread.stacktrace?.frames,
    ];
    for (final frame in frames) {
      frame.absPath = frame.absPath?.replaceFirst(_wasmFile, _wasmStubFile);
      frame.fileName = frame.fileName?.replaceFirst(_wasmFile, _wasmStubFile);
    }

    // Keep the report without the debug IDs if reading them fails, because
    // Sentry drops the event when a processor throws.
    try {
      _addDebugImages(event, frames);
    } on Object catch (_) {}
    return event;
  }

  void _addDebugImages(SentryEvent event, List<SentryStackFrame> frames) {
    final debugIdsByFile = {
      for (final MapEntry(key: stack, value: debugId)
          in readDebugIdsByStack().entries)
        ?stack.scriptUrl?.fileName: debugId,
    };
    final debugIdsByCodeFile = {
      for (final absPath in frames.map((frame) => frame.absPath).nonNulls)
        absPath: ?debugIdsByFile[absPath.fileName],
    };
    if (debugIdsByCodeFile.isEmpty) return;
    final debugMeta = event.debugMeta ??= DebugMeta();
    for (final MapEntry(key: codeFile, value: debugId)
        in debugIdsByCodeFile.entries) {
      debugMeta.addDebugImage(
        DebugImage(type: 'sourcemap', codeFile: codeFile, debugId: debugId),
      );
    }
  }
}

final _scriptUrlPattern = RegExp(r'https?://[^\s()@]+?\.js(?=:\d|\s|\)|$)');

extension on String {
  /// The first script address in this stack trace: the script that made the
  /// trace. Chrome writes
  /// `at https://…/a.js:1:2`, Firefox `@https://…/a.js:1:2`, Safari
  /// `code@https://…/a.js:1:2`.
  String? get scriptUrl => _scriptUrlPattern.firstMatch(this)?[0];

  String get fileName => Uri.tryParse(this)?.pathSegments.lastOrNull ?? this;
}
