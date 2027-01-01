import 'scene_detail.dart';
import 'shader_precompiler.dart';

/// This version lets the app compile off the web, where the tests run.
ShaderPrecompiler browserShaderPrecompiler() => const _NoShaderPrecompiler();

class _NoShaderPrecompiler implements ShaderPrecompiler {
  const _NoShaderPrecompiler();

  @override
  bool get drawsHoleFirst => false;

  @override
  Future<void> whenCompiled(SceneDetail detail) async {}
}
