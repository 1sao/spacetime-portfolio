import 'package:riverpod/riverpod.dart';

import 'browser_shader_precompiler.dart'
    if (dart.library.js_interop) 'browser_shader_precompiler_web.dart';
import 'scene_detail.dart';

final shaderPrecompilerProvider = Provider<ShaderPrecompiler>(
  (ref) => browserShaderPrecompiler(),
);

/// Compiles the scene's shaders before the scene is drawn with them.
abstract interface class ShaderPrecompiler {
  /// Whether the page can freeze while the scene's shaders compile.
  bool get isNeeded;

  /// Completes when the shaders that draw with [detail] are compiled, or at
  /// once if they cannot be compiled ahead.
  Future<void> whenCompiled(SceneDetail detail);
}
