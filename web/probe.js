// Measurement probe, injected before Flutter loads. Not part of the site.
(() => {
  const q = new URLSearchParams(location.search);
  const useNonce = q.get('nonce') !== '0';
  const nonce = Math.random().toString(36).slice(2);
  const P = (window.__probe = {
    nonce: useNonce ? nonce : null,
    programs: [],       // {id, vs, fs, linkMs, statusMs, firstDrawMs, draws}
    stalls: [],         // sync GL calls over 1 ms
    frames: [],         // {t, cpuMs, gpuMs}
    marks: [],
    gpuDisjoint: 0,
    errors: [],
  });
  const now = () => performance.now();
  const G = WebGL2RenderingContext.prototype;
  const shaderSrc = new WeakMap();
  const progInfo = new WeakMap();
  const ctxState = new WeakMap();
  let nextId = 0;
  const wrap = (name, fn) => {
    const orig = G[name];
    G[name] = function (...a) { return fn.call(this, orig, a); };
  };
  wrap('shaderSource', function (orig, [sh, src]) {
    if (useNonce) src = src + '\n// probe ' + nonce + '\n';
    shaderSrc.set(sh, src);
    return orig.call(this, sh, src);
  });
  wrap('attachShader', function (orig, [p, sh]) {
    let info = progInfo.get(p);
    if (!info) {
      info = { id: nextId++, vs: null, fs: null, linkMs: 0, statusMs: 0, compileMs: 0, firstDrawMs: null, draws: 0 };
      progInfo.set(p, info);
      P.programs.push(info);
    }
    const src = shaderSrc.get(sh) || '';
    if (/gl_FragColor|out\s+(highp\s+|mediump\s+|lowp\s+)?vec4|gl_FragData/.test(src) && !/gl_Position/.test(src)) info.fs = src; else info.vs = src;
    return orig.call(this, p, sh);
  });
  wrap('compileShader', function (orig, a) {
    const t = now(); const r = orig.apply(this, a); const d = now() - t;
    if (d > 1) P.stalls.push({ kind: 'compileShader', ms: d, t });
    return r;
  });
  wrap('linkProgram', function (orig, [p]) {
    const t = now(); const r = orig.call(this, p); const d = now() - t;
    const info = progInfo.get(p); if (info) info.linkMs += d;
    if (d > 1) P.stalls.push({ kind: 'link', id: info && info.id, ms: d, t });
    return r;
  });
  wrap('getProgramParameter', function (orig, [p, pname]) {
    const t = now(); const r = orig.call(this, p, pname); const d = now() - t;
    const info = progInfo.get(p); if (info) info.statusMs += d;
    if (d > 1) P.stalls.push({ kind: 'programStatus', id: info && info.id, ms: d, t });
    return r;
  });
  wrap('getShaderParameter', function (orig, a) {
    const t = now(); const r = orig.apply(this, a); const d = now() - t;
    if (d > 1) P.stalls.push({ kind: 'shaderStatus', ms: d, t });
    return r;
  });
  wrap('useProgram', function (orig, [p]) {
    const s = state(this); s.current = p ? progInfo.get(p) : null;
    return orig.call(this, p);
  });
  function state(ctx) {
    let s = ctxState.get(ctx);
    if (!s) { s = { current: null, query: null, pending: [], ext: undefined, draws: 0 }; ctxState.set(ctx, s); contexts.push(ctx); }
    return s;
  }
  const contexts = [];
  for (const name of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements']) {
    wrap(name, function (orig, a) {
      const s = state(this);
      s.draws++;
      if (timing && !s.query) beginQuery(this, s);
      const t = now(); const r = orig.apply(this, a); const d = now() - t;
      const info = s.current;
      if (info) {
        info.draws++;
        if (info.firstDrawMs === null) info.firstDrawMs = d;
      }
      if (d > 1) P.stalls.push({ kind: 'draw', id: info && info.id, ms: d, t, first: info && info.draws === 1 });
      return r;
    });
  }
  let timing = q.get('gpu') !== '0';
  function beginQuery(ctx, s) {
    if (s.ext === undefined) s.ext = ctx.getExtension('EXT_disjoint_timer_query_webgl2');
    if (!s.ext) return;
    s.query = ctx.createQuery();
    ctx.beginQuery(s.ext.TIME_ELAPSED_EXT, s.query);
    s.queryFrame = frameIndex;
  }
  let frameIndex = 0;
  let lastT = null;
  // Times the work of every animation frame callback.
  let cpuThisFrame = 0;
  const origRaf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (cb) => origRaf((t) => {
    const s = now(); try { cb(t); } finally { cpuThisFrame += now() - s; }
  });
  const gpuByFrame = new Map();
  function tick(t) {
    for (const ctx of contexts) {
      const s = ctxState.get(ctx);
      if (s.query) {
        ctx.endQuery(s.ext.TIME_ELAPSED_EXT);
        s.pending.push({ q: s.query, frame: s.queryFrame });
        s.query = null;
      }
      while (s.pending.length) {
        const { q: query, frame } = s.pending[0];
        if (!ctx.getQueryParameter(query, ctx.QUERY_RESULT_AVAILABLE)) break;
        s.pending.shift();
        const disjoint = ctx.getParameter(s.ext.GPU_DISJOINT_EXT);
        if (disjoint) P.gpuDisjoint++;
        else gpuByFrame.set(frame, (gpuByFrame.get(frame) || 0) + ctx.getQueryParameter(query, ctx.QUERY_RESULT) / 1e6);
        ctx.deleteQuery(query);
        const f = P.frames[frame]; if (f) f.gpuMs = gpuByFrame.get(frame);
      }
    }
    P.frames.push({ t, dt: lastT === null ? null : t - lastT, cpuMs: cpuThisFrame, gpuMs: null });
    cpuThisFrame = 0;
    lastT = t;
    frameIndex = P.frames.length;
    origRaf(tick);
  }
  origRaf(tick);
  P.mark = (name) => P.marks.push({ name, t: now(), frame: frameIndex });
  // The tour's result line.
  const origLog = console.log;
  console.log = function (...a) {
    if (typeof a[0] === 'string' && a[0].startsWith('PERF_RESULT ')) P.tour = JSON.parse(a[0].slice(12));
    if (typeof a[0] === 'string' && a[0].startsWith('PERF_MARK ')) P.mark(a[0].slice(10));
    return origLog.apply(this, a);
  };
  window.addEventListener('error', (e) => P.errors.push(String(e.message)));
  // Each change of visibility or focus, so a run with the tab hidden shows.
  P.events = [];
  const logEvent = (e) => P.events.push([e.type, Math.round(now()), document.visibilityState, document.hasFocus()]);
  for (const type of ['visibilitychange', 'blur', 'focus', 'pagehide', 'freeze', 'resume']) {
    (type === 'visibilitychange' || type === 'freeze' || type === 'resume' ? document : window).addEventListener(type, logEvent, true);
  }
  // Summaries for the driver.
  const stats = (xs) => {
    const s = xs.filter((x) => x != null).sort((a, b) => a - b);
    if (!s.length) return null;
    const pct = (p) => s[Math.min(s.length - 1, Math.floor(p * s.length))];
    return { n: s.length, mean: +(s.reduce((a, b) => a + b, 0) / s.length).toFixed(2), median: +pct(0.5).toFixed(2), p90: +pct(0.9).toFixed(2), max: +s[s.length - 1].toFixed(2) };
  };
  P.segment = (from, to) => {
    const fs = P.frames.slice(from, to);
    return { gpu: stats(fs.map((f) => f.gpuMs)), cpu: stats(fs.map((f) => f.cpuMs)), dt: stats(fs.map((f) => f.dt)) };
  };
  P.summary = () => {
    const segs = {};
    for (let i = 0; i < P.marks.length; i++) {
      const m = P.marks[i];
      if (m.name.endsWith(':start')) {
        const name = m.name.slice(0, -6);
        const end = P.marks.find((x) => x.name === name + ':stop');
        if (end) segs[name] = P.segment(m.frame + 1, end.frame);
      }
    }
    const progs = P.programs.filter((p) => p.fs);
    const sum = (k) => +progs.reduce((a, p) => a + (p[k] || 0), 0).toFixed(1);
    return {
      env: { vis: document.visibilityState, focus: document.hasFocus(), w: innerWidth, h: innerHeight, dpr: devicePixelRatio, nonce: P.nonce },
      segs,
      programs: progs.length,
      syncCompile: { linkMs: sum('linkMs'), statusMs: sum('statusMs'), firstDrawMs: sum('firstDrawMs') },
      stallsOver20: P.stalls.filter((s) => s.ms > 20).map((s) => [s.kind, s.id, Math.round(s.ms)]),
      stallTotal: Math.round(P.stalls.reduce((a, s) => a + s.ms, 0)),
      gpuDisjoint: P.gpuDisjoint,
      tour: P.tour && { startup: P.tour.startup, problems: P.tour.problems, segments: P.tour.segments },
      errors: P.errors,
      events: P.events,
      gapsOver100: P.frames.filter((f) => f.dt > 100).map((f) => [Math.round(f.t), Math.round(f.dt)]),
      threads: /[?&]mt=1/.test(location.search) ? 'multi' : 'single',
    };
  };
  P.savePrograms = (key) => {
    localStorage.setItem(key, JSON.stringify(P.programs.filter((p) => p.fs && p.vs).map((p) => ({ id: p.id, vs: p.vs.replace(/\n\/\/ probe \w+\n$/, ''), fs: p.fs.replace(/\n\/\/ probe \w+\n$/, '') }))));
    return P.programs.length;
  };
})();
// Drives the page through fixed segments and stores the summary in
// window.__probe.result. Run with __probe.run().
(() => {
  const P = window.__probe;
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const raf = () => new Promise((r) => requestAnimationFrame(r));
  const target = () => document.elementFromPoint(innerWidth / 2, innerHeight / 2);
  const wheel = (dy) => target().dispatchEvent(new WheelEvent('wheel', { deltaY: dy, deltaMode: 0, clientX: innerWidth / 2, clientY: innerHeight / 2, bubbles: true, cancelable: true, composed: true }));
  async function segment(name, ms, each) {
    P.mark(name + ':start');
    const end = performance.now() + ms;
    while (performance.now() < end) { if (each) each(); await raf(); }
    P.mark(name + ':stop');
  }
  P.run = async (opts = {}) => {
    P.result = null;
    // Waits until no new program has linked for 3 s.
    let count = -1, since = performance.now();
    while (performance.now() - since < 3000) {
      if (P.programs.length !== count) { count = P.programs.length; since = performance.now(); }
      await sleep(200);
    }
    P.readyAt = performance.now();
    await segment('Landing', opts.landing || 5000);
    // Scrolls down at a steady rate, about one view height a second.
    const step = innerHeight / 60;
    await segment('Scroll', opts.scroll || 6000, () => wheel(step));
    await sleep(2500);
    await segment('Reading', opts.reading || 4000);
    for (let i = 0; i < 200; i++) { wheel(innerHeight); await raf(); }
    await sleep(3000);
    await segment('Credits', opts.credits || 4000);
    P.result = P.summary();
    return 'done';
  };
})();
