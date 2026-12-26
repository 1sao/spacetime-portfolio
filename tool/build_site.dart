// Builds the site for Vercel: runs `flutter build web`, writes the
// telemetry config, uploads the source maps to Sentry, and writes
// `.vercel/output` for `vercel deploy --prebuilt`.
//
// Usage: dart run tool/build_site.dart
//
// It reads these environment variables, and treats a blank one as not set:
// - SENTRY_DSN: crash reports, off without it. SENTRY_RELEASE and
//   SENTRY_ENVIRONMENT label them.
// - SENTRY_AUTH_TOKEN: the upload of the source maps, needed with
//   SENTRY_DSN. The plugin reads its org and project from the `sentry`
//   section of pubspec.yaml.
// - UMAMI_WEBSITE_ID: analytics, off without it.

import 'dart:convert';
import 'dart:io';

import 'src/run.dart';

const _buildDir = 'build/web';
const _outputDir = '.vercel/output';

/// The Vercel Blob store that `/cv/` forwards to, and that
/// `tool/publish_cv.dart` uploads the CV to.
const cvStoreUrl = 'https://rk61nf20oca0cwg5.public.blob.vercel-storage.com';

Future<void> main() async {
  Directory.current = File.fromUri(Platform.script).parent.parent;
  String? variable(String name) => switch (Platform.environment[name]?.trim()) {
    '' => null,
    final value => value,
  };

  final dsn = variable('SENTRY_DSN');
  // Check the DSN and the Sentry token now, so that a bad value fails
  // before the long build.
  final sentryTunnel = dsn == null ? null : sentryTunnelFor(dsn);
  final hasSentryToken = variable('SENTRY_AUTH_TOKEN') != null;
  if (dsn != null && !hasSentryToken) {
    throw StateError(
      'SENTRY_DSN is set without SENTRY_AUTH_TOKEN: the crash reports would '
      'have no source maps.',
    );
  }

  await run('flutter', [
    'build',
    'web',
    '--wasm',
    '--source-maps',
    // Put a hash of its content in the name of each of the app's files.
    // Without this, a browser can mix its cached files of an old build with
    // the files of a new one, and the app does not start.
    '--web-content-hash',
    // Serve CanvasKit and skwasm from the site, not from Google's CDN, so
    // that a visit sends no request to Google.
    '--no-web-resources-cdn',
  ]);
  final page = File('$_buildDir/index.html');
  final assets = Directory('$_buildDir/assets').list(recursive: true);
  final assetPaths = [
    await for (final asset in assets)
      asset.path.substring('$_buildDir/'.length),
  ];
  await page.writeAsString(
    withHashedAssets(await page.readAsString(), assetPaths: assetPaths),
  );
  await File('$_buildDir/telemetry_config.js').writeAsString(
    telemetryConfigScript(
      sentryDsn: dsn,
      sentryRelease: variable('SENTRY_RELEASE'),
      sentryEnvironment: variable('SENTRY_ENVIRONMENT'),
      umamiWebsiteId: variable('UMAMI_WEBSITE_ID'),
    ),
  );
  if (hasSentryToken) {
    await run('dart', ['run', 'sentry_dart_plugin']);
    // Fail if the stub has no debug ID, because without it no WebAssembly
    // frame is readable in Sentry. The plugin only warns.
    final stub = await File('$_buildDir/stub.dart.js').readAsString();
    if (!stub.contains('debugId=')) {
      throw StateError(
        'The upload left $_buildDir/stub.dart.js without a debug ID.',
      );
    }
  }

  final output = Directory(_outputDir);
  if (await output.exists()) await output.delete(recursive: true);
  await _copyDirectory(
    Directory(_buildDir),
    Directory('$_outputDir/static'),
    // Keep the source maps off the site, which would publish the source.
    exclude: (file) => file.path.endsWith('.map'),
  );
  await File('$_outputDir/config.json').writeAsString(
    const JsonEncoder.withIndent('  ')
        .convert(vercelConfig(sentryTunnel: sentryTunnel)),
  );
}

/// Returns [page] with the path of each asset, such as
/// `assets/fonts/Saira.ttf`, replaced by the path in [assetPaths] that has
/// the content hash, such as `assets/fonts/Saira.1a2b3c4d.ttf`. Throws a
/// [StateError] if [assetPaths] has no path for an asset.
String withHashedAssets(String page, {required List<String> assetPaths}) {
  final hashedPaths = {
    for (final path in assetPaths) path.replaceFirst(_contentHash, ''): path,
  };
  return page.replaceAllMapped(
    RegExp(r'assets/[\w./-]+'),
    (match) =>
        hashedPaths[match[0]] ??
        (throw StateError('The build has no ${match[0]}.')),
  );
}

final _contentHash = RegExp(r'\.[0-9a-f]{8}(?=\.|$)');

/// The script that sets `window.telemetryConfig`, which
/// `web/telemetry.js` and the app read.
String telemetryConfigScript({
  required String? sentryDsn,
  required String? sentryRelease,
  required String? sentryEnvironment,
  required String? umamiWebsiteId,
}) {
  final config = {
    'sentryDsn': ?sentryDsn,
    'sentryRelease': ?sentryRelease,
    'sentryEnvironment': ?sentryEnvironment,
    'umamiWebsiteId': ?umamiWebsiteId,
  };
  return 'window.telemetryConfig = ${jsonEncode(config)};\n';
}

/// Where `/tunnel` sends a Sentry envelope: the envelope endpoint of the
/// project in [dsn], a DSN such as `https://KEY@o1.ingest.de.sentry.io/2`.
/// Throws a [FormatException] if [dsn] is not a Sentry DSN.
Uri sentryTunnelFor(String dsn) {
  final uri = Uri.parse(dsn);
  final projectId = uri.pathSegments.lastOrNull;
  if (uri.scheme != 'https' ||
      uri.userInfo.isEmpty ||
      projectId == null ||
      !RegExp(r'^\d+$').hasMatch(projectId)) {
    throw FormatException('Not a Sentry DSN', dsn);
  }
  return Uri.https(uri.host, '/api/$projectId/envelope/', {
    'sentry_key': uri.userInfo.split(':').first,
  });
}

/// The Build Output API's config. See
/// https://vercel.com/docs/build-output-api/configuration.
Map<String, Object> vercelConfig({required Uri? sentryTunnel}) => {
  'version': 3,
  'routes': [
    {
      // Leave out the CV, because some browsers show an empty page instead of
      // a PDF with these headers.
      'src': '/(?!cv/).*',
      // Let skwasm draw on a thread of its own.
      'headers': {
        'Cross-Origin-Opener-Policy': 'same-origin',
        'Cross-Origin-Embedder-Policy': 'require-corp',
      },
      'continue': true,
    },
    if (sentryTunnel != null)
      {
        'src': '/tunnel',
        'methods': ['POST'],
        'dest': sentryTunnel.toString(),
      },
    {
      'src': '/insights/script\\.js',
      'dest': 'https://cloud.umami.is/script.js',
    },
    // Pass the visitor's address and country on to Umami. Without them,
    // Umami sees Vercel's server instead: it gives every visit the
    // server's country, and counts visitors with the same browser as one.
    // Umami keeps no address.
    for (final (vercelHeader, umamiHeader) in [
      ('x-real-ip', 'x-umami-client-ip'),
      ('x-vercel-ip-country', 'x-umami-client-country'),
    ])
      {
        'src': '/insights/api/send',
        'has': [
          {'type': 'header', 'key': vercelHeader, 'value': '(?<value>.+)'},
        ],
        'transforms': [
          {
            'type': 'request.headers',
            'op': 'set',
            'target': {'key': umamiHeader},
            'args': r'$value',
          },
        ],
        'continue': true,
      },
    {
      'src': '/insights/api/send',
      'methods': ['POST'],
      'dest': 'https://gateway.umami.is/api/send',
    },
    // Serve the CV's HTML and PDF from the Blob store.
    {'src': '/cv/(.*)', 'dest': '$cvStoreUrl/cv/\$1'},
    {'handle': 'filesystem'},
    // Serve the app's page for its routes, such as /licenses. A path with a
    // dot is a file, so a missing file stays a 404.
    {'src': '/[^.]*', 'dest': '/index.html'},
    // Let browsers keep the files that have a content hash in their names.
    // Do this only for a file that exists, because a browser would keep a 404
    // too.
    {'handle': 'hit'},
    {
      'src': r'/(main\.dart\.[0-9a-f]{8}\.(js|mjs|wasm)|assets/.*)',
      'headers': {'Cache-Control': 'public, max-age=31536000, immutable'},
      'continue': true,
    },
  ],
};

Future<void> _copyDirectory(
  Directory from,
  Directory to, {
  required bool Function(File file) exclude,
}) async {
  await for (final entity in from.list(recursive: true)) {
    if (entity is! File || exclude(entity)) continue;
    final target = File(
      '${to.path}/${entity.path.substring(from.path.length + 1)}',
    );
    await target.parent.create(recursive: true);
    await entity.copy(target.path);
  }
}
