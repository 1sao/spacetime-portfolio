// Checks in Chrome that the built site starts, that it recovers from a failed
// download and from a lost WebGL context, and that the loading notice offers a
// reload when the site cannot recover.
//
// Usage: dart run tool/check_start.dart [--chrome <path>]
//
// Run it after tool/build_site.dart.

import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:puppeteer/puppeteer.dart' hide Request, Response;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';

const _siteDir = '.vercel/output/static';
const _macChrome =
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'chrome',
      defaultsTo: _macChrome,
      help: 'The Chrome binary. The default is the path on macOS.',
    );
  final options = parser.parse(arguments);
  Directory.current = File.fromUri(Platform.script).parent.parent;

  var failingPath = '';
  var downloadsToFail = 0;
  var stallsDownloads = false;
  final site = createStaticHandler(_siteDir, defaultDocument: 'index.html');
  FutureOr<Response> respond(Request request) {
    if (downloadsToFail > 0 && request.url.path.startsWith(failingPath)) {
      downloadsToFail--;
      return stallsDownloads
          ? Completer<Response>().future
          : Response.notFound('');
    }
    return site(request);
  }

  final server = await shelf_io.serve(respond, InternetAddress.loopbackIPv4, 0);
  final browser = await puppeteer.launch(
    executablePath: options.option('chrome'),
    defaultViewport: const DeviceViewport(width: 1280, height: 800),
    // Let WebGL draw on the CPU, because CI has no GPU.
    args: ['--enable-unsafe-swiftshader'],
  );
  try {
    Future<Page> open() async {
      final page = await browser.newPage();
      // Without this, Chrome takes the files of the last visit from its
      // cache, and no download fails.
      await page.setCacheEnabled(false);
      await page.goto(
        'http://${server.address.host}:${server.port}/',
        wait: Until.domContentLoaded,
      );
      return page;
    }

    // Fail the app's first file, and then the renderer. A page asks for each
    // once, so each failed download is one failed start.
    for (final path in ['main.dart.', 'canvaskit/skwasm.wasm']) {
      for (final (failedDownloads, name, isDone) in [
        (0, 'The site starts.', _hasStarted),
        (1, 'After a failed download, a reload starts the site.', _hasStarted),
        (2, 'After two, the notice offers a reload.', _offersReload),
      ]) {
        failingPath = path;
        downloadsToFail = failedDownloads;
        final page = await open();
        await page.waitForFunction(isDone, timeout: _timeout);
        await page.close();
        stdout.writeln('$path: $name');
      }
    }

    downloadsToFail = 1;
    stallsDownloads = true;
    final stalledPage = await open();
    await stalledPage.waitForFunction(_offersReload, timeout: _timeout);
    await stalledPage.close();
    stdout.writeln('When a download stalls, the notice offers a reload.');

    final page = await open();
    await page.waitForFunction(_hasStarted, timeout: _timeout);
    await page.evaluate<void>(_loseContextInNextFrame);
    await page.waitForFunction(_hasStartedAgain, timeout: _timeout);
    await page.close();
    stdout.writeln('After a lost WebGL context, a reload starts the site.');
  } finally {
    await browser.close();
    await server.close(force: true);
  }
}

const _timeout = Duration(minutes: 3);

// The app removes the notice when it has drawn its scene.
const _hasStarted =
    "() => document.readyState === 'complete' && "
    "!document.getElementById('loading-notice')";

const _offersReload =
    "() => document.querySelector('#loading-notice button')"
    '?.checkVisibility()';

// Loses the context between the drawing of a frame and its capture. Without
// cross-origin isolation, which this server does not set, skwasm draws on the
// page's thread, so the page can change the canvas. A getter, because an error
// that a function from this script throws has no text, and the site reads it.
const _loseContextInNextFrame = """
() => {
  window.isBeforeReload = true;
  const canvasPrototype = OffscreenCanvas.prototype;
  const capture = canvasPrototype.transferToImageBitmap;
  Object.defineProperty(canvasPrototype, 'transferToImageBitmap', {
    get() {
      const context = this.getContext('webgl2');
      context.getExtension('WEBGL_lose_context').loseContext();
      return capture;
    },
  });
}
""";

const _hasStartedAgain =
    "() => !window.isBeforeReload && document.readyState === 'complete' && "
    "!document.getElementById('loading-notice')";
