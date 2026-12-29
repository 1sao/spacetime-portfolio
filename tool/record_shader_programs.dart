// Records the WebGL programs that the built site draws with, for
// `web/shader_precompiler.js`: runs the build in Chrome, and writes
// `build/web/shader_programs.json`. Run it after each build.
//
// Usage: dart run tool/record_shader_programs.dart [--chrome <path>]
//
// TODO: Build and record with one command, so that no build goes out with an
// old recording. `flutter build web` keeps the file of the last one.

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:puppeteer/puppeteer.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';

import 'src/gpu_renderer.dart';

const _buildDir = 'build/web';
const _programsPath = '$_buildDir/shader_programs.json';
const _macChrome =
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

// Only on Windows can the site draw the hole before the full scene
// (`drawsHoleFirst` in `web/shader_precompiler.js`).
const _windowsUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'chrome',
      defaultsTo: _macChrome,
      help: 'The Chrome binary. The default is the path on macOS.',
    );
  final options = parser.parse(arguments);
  Directory.current = File.fromUri(Platform.script).parent.parent;

  // This run must not compile the programs of the last one.
  final programsFile = File(_programsPath);
  if (await programsFile.exists()) await programsFile.delete();

  final server = await shelf_io.serve(
    createStaticHandler(_buildDir, defaultDocument: 'index.html'),
    InternetAddress.loopbackIPv4,
    0,
  );
  final browser = await puppeteer.launch(
    executablePath: options.option('chrome'),
    defaultViewport: const DeviceViewport(width: 1280, height: 800),
  );
  try {
    stdout.writeln('GPU: ${await browser.gpuRenderer}');
    final page = await browser.newPage();
    await page.setUserAgent(_windowsUserAgent);
    await page.evaluateOnNewDocument(_webGlRecorder);
    await page.goto('http://${server.address.host}:${server.port}/');
    await page.waitForFunction(_hasBodyPrograms, timeout: _timeout);
    // Scroll through the sections, so that the recording has the programs
    // that only the sections draw.
    // TODO: Scroll until the URL's fragment is the last section, once the URL
    // follows the section in view.
    await page.mouse.move(const Point(640, 400));
    for (var i = 0; i < 40; i++) {
      await page.mouse.wheel(deltaY: 400);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    await page.waitForFunction(_hasNoNewPrograms, timeout: _timeout);
    final recording = await page.evaluate<Map<String, Object?>>(_recording);
    await programsFile.writeAsString(jsonEncode(recording));
    final programs = recording['programs']! as Map<String, Object?>;
    for (final MapEntry(key: detail, value: list) in programs.entries) {
      stdout.writeln('$detail: ${(list! as List).length} programs');
    }
  } finally {
    await browser.close();
    await server.close();
  }
}

const _timeout = Duration(minutes: 1);

const _webGlRecorder = r'''
(() => {
  const gl = WebGL2RenderingContext.prototype;
  const { shaderSource, attachShader, bindAttribLocation, linkProgram } = gl;
  const { getExtension } = gl;
  const sources = new WeakMap();
  const recorded = new WeakMap();
  const recordOf = (program) => {
    if (!recorded.has(program)) {
      recorded.set(program, { attributeBindings: [] });
    }
    return recorded.get(program);
  };
  const extensions = new Set();
  const programs = [];
  window.recording = {
    contextAttributes: null,
    extensions,
    programs,
    lastLinkTime: 0,
  };

  for (const canvas of [HTMLCanvasElement, OffscreenCanvas]) {
    const { getContext } = canvas.prototype;
    canvas.prototype.getContext = function (type, attributes) {
      // Flutter also makes a context without attributes, to find the version.
      if (type === 'webgl2' && attributes) {
        window.recording.contextAttributes = attributes;
      }
      return getContext.call(this, type, attributes);
    };
  }
  gl.getExtension = function (name) {
    const extension = getExtension.call(this, name);
    if (extension) extensions.add(name);
    return extension;
  };
  gl.shaderSource = function (shader, source) {
    sources.set(shader, source);
    return shaderSource.call(this, shader, source);
  };
  gl.attachShader = function (program, shader) {
    const type = this.getShaderParameter(shader, this.SHADER_TYPE);
    recordOf(program)[type === this.VERTEX_SHADER ? 'vertex' : 'fragment'] =
      sources.get(shader);
    return attachShader.call(this, program, shader);
  };
  gl.bindAttribLocation = function (program, index, name) {
    recordOf(program).attributeBindings.push([index, name]);
    return bindAttribLocation.call(this, program, index, name);
  };
  gl.linkProgram = function (program) {
    programs.push(recordOf(program));
    window.recording.lastLinkTime = performance.now();
    return linkProgram.call(this, program);
  };
})()
''';

// The detail of the scene that first needs a program, by its uniforms.
const _detailOf = '''
({ fragment }) => {
  const has = (uniform) => fragment.includes(uniform);
  const isPlanetBake = has('uKind') && !has('uPull');
  return has('uLook') || isPlanetBake ? 'full' : 'hole';
}
''';

// The programs of a Kepler and of a ringed planet.
const _hasBodyPrograms =
    '() => window.recording.programs'
    ".filter(({ fragment }) => fragment.includes('uLook')).length >= 2";

// No program was linked for a second.
const _hasNoNewPrograms =
    '() => performance.now() - window.recording.lastLinkTime > 1000';

const _recording =
    '''
() => {
  const { contextAttributes, extensions, programs } = window.recording;
  const details = { hole: [], full: [] };
  const detailOf = $_detailOf;
  for (const program of programs) details[detailOf(program)].push(program);
  return {
    contextAttributes,
    extensions: [...extensions],
    programs: details,
  };
}
''';
