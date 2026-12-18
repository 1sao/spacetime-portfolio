import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html;
import 'package:spacetime_portfolio/app.dart';
import 'package:spacetime_portfolio/scene/render/loading/loading_cover_color.dart';

void main() {
  final page = html.parse(File('web/index.html').readAsStringSync());

  /// The `content` of every `<meta>` whose [attribute] is [value], such as
  /// `name="description"`. A list, so a duplicate tag fails the comparison.
  List<String?> metaContents(String attribute, String value) => [
    for (final tag in page.querySelectorAll('meta[$attribute="$value"]'))
      tag.attributes['content'],
  ];

  final titles = [for (final tag in page.querySelectorAll('title')) tag.text];
  final descriptions = metaContents('name', 'description');

  test('there is one title and one description', () {
    expect(titles, [isNotEmpty]);
    expect(descriptions, [isNotEmpty]);
  });

  test('link-preview tags repeat the title and description', () {
    expect(
      {
        'og:title': metaContents('property', 'og:title'),
        'og:description': metaContents('property', 'og:description'),
        'og:type': metaContents('property', 'og:type'),
        'twitter:card': metaContents('name', 'twitter:card'),
      },
      {
        'og:title': titles,
        'og:description': descriptions,
        'og:type': ['website'],
        'twitter:card': ['summary'],
      },
    );
  });

  test('the app keeps the page title once it starts', () {
    expect([App.title], titles);
  });

  test('every icon link points to a file in web/', () {
    final hrefs = [
      for (final link in page.querySelectorAll('link[rel~="icon"]'))
        link.attributes['href'],
      for (final link in page.querySelectorAll('link[rel="apple-touch-icon"]'))
        link.attributes['href'],
    ];
    expect(hrefs, isNotEmpty);
    expect(
      {for (final href in hrefs) href: File('web/$href').existsSync()},
      {for (final href in hrefs) href: true},
    );
  });

  test('the page and the app share one background color', () {
    final styles = page.querySelectorAll('style').map((style) => style.text);
    final cssBackground = RegExp(r'html, body\s*\{\s*background:\s*(#\w+)');
    final colors = {
      'theme-color meta': metaContents('name', 'theme-color'),
      'page background': [
        for (final css in styles)
          for (final match in cssBackground.allMatches(css)) match[1],
      ],
    };
    final hexRgb = (App.backgroundColor.toARGB32() & 0xFFFFFF).toRadixString(
      16,
    );
    final background = '#${hexRgb.padLeft(6, '0')}';
    expect(
      {
        for (final MapEntry(key: where, value: hexes) in colors.entries)
          where: [for (final hex in hexes) '$hex'.toLowerCase()],
      },
      {
        for (final where in colors.keys) where: [background],
      },
    );
  });

  test('the telemetry scripts load before the app, and report nothing '
      'without a build', () {
    final scripts = [
      for (final script in page.querySelectorAll('script[src]'))
        script.attributes['src']!,
    ];
    const telemetryScripts = [
      'telemetry_config.js',
      'telemetry.js',
      'stub.dart.js',
    ];
    expect(scripts.where(telemetryScripts.contains), telemetryScripts);
    expect(
      scripts.indexOf('stub.dart.js'),
      lessThan(scripts.indexOf('flutter_bootstrap.js')),
    );
    expect(
      File('web/telemetry_config.js').readAsStringSync(),
      contains('window.telemetryConfig = null;'),
    );
  });

  test("the scene's loading cover has the loading notice's color", () {
    final styles = page.querySelectorAll('style').map((style) => style.text);
    final noticeBackground = RegExp(
      r'#loading-notice\s*\{[^}]*background:\s*(#\w+)',
    );
    final hexRgb = (loadingCoverColor.toARGB32() & 0xFFFFFF).toRadixString(16);
    expect(
      [
        for (final css in styles)
          for (final match in noticeBackground.allMatches(css))
            match[1]!.toLowerCase(),
      ],
      ['#${hexRgb.padLeft(6, '0')}'],
    );
  });

  test('every image of the loading notice is a file in web/', () {
    final sources = [
      for (final image in page.querySelectorAll('#loading-notice img'))
        image.attributes['src'],
    ];
    expect(sources, isNotEmpty);
    expect(
      {for (final src in sources) src: File('web/$src').existsSync()},
      {for (final src in sources) src: true},
    );
  });
}
