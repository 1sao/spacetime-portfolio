// Compiles the site's WebGL programs before the app draws with them.
//
// On Direct3D, a program compiles when it first draws, and the page freezes
// until it is done. This script compiles the same programs in a context of its
// own, in parallel, and the page stays smooth. The browser then finds them in
// its cache when the app compiles them.
//
// The cache needs the same text and the same context settings as the app's.
// tool/record_shader_programs.dart records both from a run of the build.
//
// Where the programs cannot be compiled ahead, the page freezes for a second
// or two when the bodies first draw.
//
// TODO: Detect an old recording. Store the Flutter version and a hash of the
// built shaders in it, and ignore a recording that does not match the build.
window.shaderPrecompiler = (() => {
  // Only Windows has Direct3D, and only Chromium browsers get the build that
  // is recorded.
  const isNeeded = /Windows.*Chrome\//.test(navigator.userAgent);
  // TODO: Remove the step that draws the scene without the bodies while their
  // programs compile, or turn it on again. Keep `SceneDetail.hole`, which the
  // scene shows if the bodies fail to load. The step is off because the bodies
  // show sooner when all the programs compile at once, but the loading notice
  // then waits for all of them.
  const drawsHoleFirst = false;
  const compiles = isNeeded ? startCompiles() : {};
  return {
    drawsHoleFirst: isNeeded && drawsHoleFirst,
    hole: whenCompiled('hole'),
    full: whenCompiled('full'),
  };

  async function whenCompiled(detail) {
    try {
      await (await compiles)[detail];
    } catch (error) {
      console.warn(`The ${detail} scene is not compiled ahead.`, error);
    }
  }

  // Returns a promise for each detail.
  async function startCompiles() {
    const response = await fetch('shader_programs.json');
    const { contextAttributes, extensions, programs } = await response.json();
    const gl = new OffscreenCanvas(1, 1)
      .getContext('webgl2', contextAttributes);
    for (const extension of extensions) gl.getExtension(extension);
    const parallel = gl.getExtension('KHR_parallel_shader_compile');
    const info = gl.getExtension('WEBGL_debug_renderer_info');
    const renderer = info && gl.getParameter(info.UNMASKED_RENDERER_WEBGL);
    if (!parallel || !renderer?.includes('Direct3D')) return {};

    if (!drawsHoleFirst) {
      const all = compile([...programs.hole, ...programs.full]);
      return { hole: all, full: all };
    }

    // One step after the other, so that the hole's step gets all the threads.
    const hole = compile(programs.hole);
    const full = hole.then(() => compile(programs.full));
    return { hole, full };

    async function compile(records) {
      const programs = records.map(startCompile);
      const isPending = (program) =>
        !gl.isContextLost() &&
        !gl.getProgramParameter(program, parallel.COMPLETION_STATUS_KHR);
      while (programs.some(isPending)) {
        await new Promise((resolve) => setTimeout(resolve, 10));
      }
    }

    function startCompile({ vertex, fragment, attributeBindings }) {
      const program = gl.createProgram();
      for (const [type, source] of [
        [gl.VERTEX_SHADER, vertex],
        [gl.FRAGMENT_SHADER, fragment],
      ]) {
        const shader = gl.createShader(type);
        gl.shaderSource(shader, source);
        gl.compileShader(shader);
        gl.attachShader(program, shader);
      }
      for (const [index, name] of attributeBindings) {
        gl.bindAttribLocation(program, index, name);
      }
      gl.linkProgram(program);
      return program;
    }
  }
})();
