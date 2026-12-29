import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/cv/cv_files.dart';

import '../../tool/build_site.dart';

void main() {
  group('sentryTunnelFor', () {
    test("points at the envelope endpoint of the DSN's project", () {
      expect(
        sentryTunnelFor('https://abc123@o42.ingest.de.sentry.io/7'),
        Uri.parse(
          'https://o42.ingest.de.sentry.io/api/7/envelope/?sentry_key=abc123',
        ),
      );
    });

    test('drops a secret key after the public one', () {
      expect(
        sentryTunnelFor('https://pub:secret@o1.ingest.sentry.io/2')
            .queryParameters,
        {'sentry_key': 'pub'},
      );
    });

    test('rejects a value that is not a DSN', () {
      for (final dsn in [
        'http://key@o1.ingest.sentry.io/2',
        'https://o1.ingest.sentry.io/2',
        'https://key@o1.ingest.sentry.io',
        // A trailing line break, which main trims but another caller may
        // pass.
        'https://key@o1.ingest.sentry.io/2\n',
      ]) {
        expect(() => sentryTunnelFor(dsn), throwsFormatException, reason: dsn);
      }
    });
  });

  group('telemetryConfigScript', () {
    Object? configIn(String script) {
      const prefix = 'window.telemetryConfig = ';
      expect(script, startsWith(prefix));
      expect(script, endsWith(';\n'));
      return jsonDecode(
        script.substring(prefix.length, script.length - ';\n'.length),
      );
    }

    test('names only the values that are set', () {
      expect(
        configIn(
          telemetryConfigScript(
            sentryDsn: 'https://key@o1.ingest.sentry.io/2',
            sentryRelease: null,
            sentryEnvironment: 'preview',
            umamiWebsiteId: null,
          ),
        ),
        {
          'sentryDsn': 'https://key@o1.ingest.sentry.io/2',
          'sentryEnvironment': 'preview',
        },
      );
    });

    test('writes each value as a JSON string', () {
      expect(
        configIn(
          telemetryConfigScript(
            sentryDsn: null,
            sentryRelease: 'a "quoted";\nline',
            sentryEnvironment: null,
            umamiWebsiteId: null,
          ),
        ),
        {'sentryRelease': 'a "quoted";\nline'},
      );
    });
  });

  group('withHashedAssets', () {
    test('gives each asset in the page its hashed path', () {
      expect(
        withHashedAssets(
          'url("assets/fonts/Saira.ttf") url("favicon.ico")',
          assetPaths: ['assets/fonts/Saira.1a2b3c4d.ttf'],
        ),
        'url("assets/fonts/Saira.1a2b3c4d.ttf") url("favicon.ico")',
      );
    });

    test('rejects a page that names an asset the build does not have', () {
      expect(
        () => withHashedAssets('url("assets/fonts/Saira.ttf")', assetPaths: []),
        throwsStateError,
      );
    });
  });

  group('vercelConfig', () {
    List<Object?> routesOf(Map<String, Object> config) =>
        config['routes']! as List<Object?>;
    Iterable<Object?> sources(Map<String, Object> config) => [
      for (final route in routesOf(config)) (route! as Map)['src'],
    ];

    test('forwards /tunnel only when there is a tunnel', () {
      final tunnel = Uri.parse('https://sentry.example/api/2/envelope/');
      expect(
        routesOf(vercelConfig(sentryTunnel: tunnel)),
        contains(
          equals({
            'src': '/tunnel',
            'methods': ['POST'],
            'dest': '$tunnel',
          }),
        ),
      );
      expect(
        sources(vercelConfig(sentryTunnel: null)),
        isNot(contains('/tunnel')),
      );
    });

    test('forwards the Sentry, Umami and CV paths before it serves files', () {
      final routes = routesOf(
        vercelConfig(sentryTunnel: Uri.parse('https://sentry.example/')),
      );
      final filesystem = routes.indexWhere(
        (route) => route is Map && route['handle'] == 'filesystem',
      );
      String? destinationOf(String path) {
        for (final route in routes.take(filesystem)) {
          if (route case {'src': final String src, 'dest': final String dest}
              when RegExp('^$src\$').hasMatch(path)) {
            return dest;
          }
        }
        return null;
      }

      // telemetry.js loads Umami's script, Umami posts its events, the
      // crash reports post to /tunnel, and the app loads the CV.
      expect(
        {
          for (final path in [
            '/tunnel',
            '/insights/script.js',
            '/insights/api/send',
            '/$cvHtmlPath',
            '/$cvPdfPath',
          ])
            path: destinationOf(path),
        },
        {
          '/tunnel': 'https://sentry.example/',
          '/insights/script.js': 'https://cloud.umami.is/script.js',
          '/insights/api/send': 'https://gateway.umami.is/api/send',
          '/$cvHtmlPath': '$cvStoreUrl/cv/\$1',
          '/$cvPdfPath': '$cvStoreUrl/cv/\$1',
        },
      );
    });

    test("passes the visitor's address and country on to Umami", () {
      expect(
        {
          for (final route in routesOf(vercelConfig(sentryTunnel: null)))
            if (route case {
              'src': '/insights/api/send',
              'has': [{'key': final String vercelHeader}],
              'transforms': [{'target': {'key': final String umamiHeader}}],
            })
              vercelHeader: umamiHeader,
        },
        {
          'x-real-ip': 'x-umami-client-ip',
          'x-vercel-ip-country': 'x-umami-client-country',
        },
      );
    });

    test('sends the isolation headers with every response but the CV', () {
      final config = vercelConfig(sentryTunnel: null);
      expect(routesOf(config).first, {
        'src': anything,
        'headers': {
          'Cross-Origin-Opener-Policy': 'same-origin',
          'Cross-Origin-Embedder-Policy': 'require-corp',
        },
        'continue': true,
      });
      final isolatedRoute = RegExp('^${sources(config).first}\$');
      expect(
        {
          for (final path in [
            '/',
            '/privacy',
            '/main.dart.wasm',
            '/$cvPdfPath',
          ])
            path: isolatedRoute.hasMatch(path),
        },
        {
          '/': true,
          '/privacy': true,
          '/main.dart.wasm': true,
          '/$cvPdfPath': false,
        },
      );
    });

    test("serves the app's page for paths that are not files", () {
      final routes = routesOf(vercelConfig(sentryTunnel: null));
      const appSource = '/[^.]*';
      expect(
        routes,
        containsAllInOrder([
          equals({'handle': 'filesystem'}),
          equals({'src': appSource, 'dest': '/index.html'}),
        ]),
      );
      final appRoute = RegExp('^$appSource\$');
      expect(
        {
          for (final path in ['/', '/licenses', '/privacy', '/main.dart.js'])
            path: appRoute.hasMatch(path),
        },
        {
          '/': true,
          '/licenses': true,
          '/privacy': true,
          '/main.dart.js': false,
        },
      );
    });

    test('lets browsers keep only the files with a content hash', () {
      final routes = routesOf(vercelConfig(sentryTunnel: null));
      // The routes after this one apply only to a file that exists.
      final hit = routes.indexWhere(
        (route) => route is Map && route['handle'] == 'hit',
      );
      final keptSources = [
        for (final route in routes.skip(hit))
          if (route case {
            'src': final String src,
            'headers': {'Cache-Control': 'public, max-age=31536000, immutable'},
          })
            RegExp('^$src\$'),
      ];
      expect(
        {
          for (final path in [
            '/main.dart.1a2b3c4d.js',
            '/main.dart.1a2b3c4d.mjs',
            '/main.dart.1a2b3c4d.wasm',
            '/assets/fonts/Saira.1a2b3c4d.ttf',
            '/index.html',
            '/flutter_bootstrap.js',
            '/canvaskit/skwasm.wasm',
          ])
            path: keptSources.any((source) => source.hasMatch(path)),
        },
        {
          '/main.dart.1a2b3c4d.js': true,
          '/main.dart.1a2b3c4d.mjs': true,
          '/main.dart.1a2b3c4d.wasm': true,
          '/assets/fonts/Saira.1a2b3c4d.ttf': true,
          '/index.html': false,
          '/flutter_bootstrap.js': false,
          '/canvaskit/skwasm.wasm': false,
        },
      );
    });
  });
}
