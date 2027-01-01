import 'dart:js_interop';

import 'scene_detail.dart';
import 'shader_precompiler.dart';

ShaderPrecompiler browserShaderPrecompiler() =>
    _BrowserShaderPrecompiler(_shaderPrecompiler);

/// Gives the app the promises of `web/shader_precompiler.js`.
class _BrowserShaderPrecompiler implements ShaderPrecompiler {
  _BrowserShaderPrecompiler(this._script);

  final _ShaderPrecompilerScript _script;

  @override
  bool get drawsHoleFirst => _script.drawsHoleFirst;

  @override
  Future<void> whenCompiled(SceneDetail detail) => switch (detail) {
    SceneDetail.hole => _script.hole.toDart,
    SceneDetail.full => _script.full.toDart,
  };
}

@JS('shaderPrecompiler')
external _ShaderPrecompilerScript get _shaderPrecompiler;

extension type _ShaderPrecompilerScript(JSObject _) implements JSObject {
  external bool get drawsHoleFirst;
  external JSPromise<JSAny?> get hole;
  external JSPromise<JSAny?> get full;
}
