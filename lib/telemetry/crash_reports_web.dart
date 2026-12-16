import 'dart:js_interop';
import 'dart:typed_data';

import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:web/web.dart' as web;

import 'source_map_frames.dart';

/// Runs the app with crash reports to Sentry, if `telemetry_config.js` sets
/// a Sentry DSN.
///
/// Sentry's browser SDK is not loaded, because the app's start would wait
/// for one more script.
Future<void> runWithCrashReports(void Function() runApp) async {
  final config = _telemetryConfig;
  final dsn = config?.sentryDsn;
  if (config == null || dsn == null) return runApp();
  // Run the app once, also when SentryFlutter.init throws after it ran
  // appRunner, so that crash reports never keep the site from starting.
  var hasRun = false;
  void runOnce() {
    if (hasRun) return;
    hasRun = true;
    runApp();
  }

  try {
    await SentryFlutter.init(
      (options) => options
        ..dsn = dsn
        ..release = config.sentryRelease
        ..environment = config.sentryEnvironment
        ..transport = _TunnelTransport(options)
        ..autoInitializeNativeSdk = false
        ..sendDefaultPii = false
        ..enableAutoSessionTracking = false
        ..addEventProcessor(_BrowserErrorTypes())
        ..addEventProcessor(
          SourceMapFrames(readDebugIdsByStack: _readDebugIdsByStack),
        ),
      appRunner: () {
        runOnce();
        _earlyErrors?.take(_reportBrowserError.toJS);
      },
    );
  } on Object {
    runOnce();
  }
}

/// Sends envelopes to `/tunnel` on the site, which the host forwards to
/// Sentry, because ad blockers stop requests to Sentry's address. Drops an
/// envelope that fails to send.
class _TunnelTransport implements Transport {
  _TunnelTransport(this._options);

  final SentryOptions _options;

  /// A `keepalive` request can outlive the page, so a report sent as the
  /// visitor leaves still goes out. Browsers refuse it while the bodies of
  /// all keepalive requests in flight pass 64 KiB. Stay under that, because
  /// Umami's tracker sends its events with keepalive too.
  static const _maxKeepaliveBytes = 60 * 1024;

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    envelope.header.sentAt = DateTime.now().toUtc();
    final body = BytesBuilder(copy: false);
    await envelope.envelopeStream(_options).forEach(body.add);
    final bytes = body.takeBytes();
    final canKeepAlive = bytes.length <= _maxKeepaliveBytes;
    var result = await _post(bytes, keepalive: canKeepAlive);
    // Send again without keepalive a request that did not go out, because
    // other requests in flight may fill the keepalive limit.
    if (result == .notSent && canKeepAlive) {
      result = await _post(bytes, keepalive: false);
    }
    if (result != .taken) return const SentryId.empty();
    return envelope.header.eventId ?? const SentryId.empty();
  }

  Future<_PostResult> _post(Uint8List bytes, {required bool keepalive}) async {
    try {
      final response = await web.window
          .fetch(
            'tunnel'.toJS,
            web.RequestInit(
              method: 'POST',
              body: bytes.toJS,
              keepalive: keepalive,
            ),
          )
          .toDart;
      return response.ok ? .taken : .rejected;
    } on Object {
      return .notSent;
    }
  }
}

enum _PostResult { taken, rejected, notSent }

/// An error that the browser reported outside the app, such as a script
/// that did not load.
class BrowserError implements Exception {
  BrowserError(this.type, this.message);

  /// Such as `TypeError`. Sentry shows it as the error's type.
  final String type;
  final String message;

  @override
  String toString() => message;
}

/// Names each [BrowserError] in an event by its [BrowserError.type].
/// Without this, Sentry names it by the class name that the build
/// shortened, such as `minified:Class2448`. Not an ExceptionTypeIdentifier,
/// because Sentry keeps the first name that one gives for each class.
class _BrowserErrorTypes implements EventProcessor {
  @override
  SentryEvent? apply(SentryEvent event, Hint hint) {
    for (final exception in event.exceptions ?? const <SentryException>[]) {
      if (exception.throwable case final BrowserError error) {
        exception.type = error.type;
      }
    }
    return event;
  }
}

void _reportBrowserError(_CaughtError error) {
  final stack = error.stack;
  Sentry.captureException(
    BrowserError(error.type, error.message),
    stackTrace: stack == null ? null : StackTrace.fromString(stack),
  );
}

Map<String, String> _readDebugIdsByStack() {
  final ids = _sentryDebugIds?.dartify();
  if (ids is! Map) return const {};
  return {
    for (final MapEntry(:key, :value) in ids.entries)
      if (key is String && value is String) key: value,
  };
}

@JS('telemetryConfig')
external _TelemetryConfig? get _telemetryConfig;

/// What the build sets in `telemetry_config.js`.
extension type _TelemetryConfig._(JSObject _) implements JSObject {
  external String? get sentryDsn;
  external String? get sentryRelease;
  external String? get sentryEnvironment;
}

@JS('earlyErrors')
external _EarlyErrors? get _earlyErrors;

/// The errors that `web/telemetry.js` catches in the browser.
extension type _EarlyErrors._(JSObject _) implements JSObject {
  /// Gives [handler] the errors caught so far, and each error after them.
  /// `telemetry.js` then stops sending them itself.
  external void take(JSFunction handler);
}

extension type _CaughtError._(JSObject _) implements JSObject {
  external String get type;
  external String get message;
  external String? get stack;
}

@JS('_sentryDebugIds')
external JSObject? get _sentryDebugIds;
