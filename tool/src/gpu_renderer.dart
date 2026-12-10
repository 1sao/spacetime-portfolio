import 'package:puppeteer/puppeteer.dart';

extension GpuRenderer on Browser {
  /// The name of the GPU that WebGL draws with. Throws if it draws without one.
  Future<String> get gpuRenderer async {
    final page = await newPage();
    try {
      final renderer = await page.evaluate<String>('''() => {
        const gl = document.createElement('canvas').getContext('webgl2');
        if (!gl) return 'no WebGL2';
        const info = gl.getExtension('WEBGL_debug_renderer_info');
        return gl.getParameter(
          info ? info.UNMASKED_RENDERER_WEBGL : gl.RENDERER,
        );
      }''');
      if (renderer.contains('SwiftShader')) {
        throw StateError('Chrome draws without the GPU: $renderer');
      }
      return renderer;
    } finally {
      await page.close();
    }
  }
}
