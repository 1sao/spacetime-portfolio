# spacetime_portfolio

A portfolio as one scrolling page over a live star system, built with
Flutter for the web.

`docs/architecture.md` explains how the site is put together and why.

## Running it

Needs Flutter 3.50 or later.

```sh
flutter run -d chrome                  # serve the site and open Chrome
flutter build web --wasm               # build the site into build/web
dart run tool/record_shader_programs.dart # then record its WebGL programs
flutter test                           # run the tests
dart run tool/measure_performance.dart # time start-up and frames in Chrome
```

A build with `--wasm` holds the site twice, compiled to WebAssembly and
to JavaScript, and the browser loads one of them (see
`docs/architecture.md`). `flutter run` without `--wasm` serves the
JavaScript copy, which is the one that supports hot reload. To try the
WebAssembly copy as a visitor gets it, run
`flutter run -d chrome --wasm --release --no-cross-origin-isolation`.

`tool/record_shader_programs.dart` runs the built site in Chrome and
writes the WebGL programs that it draws with into the build.
`web/shader_precompiler.js` compiles them when a visitor on Windows opens
the site, before the app needs them. Without this step, the site works, but
it freezes for seconds on a first visit from Windows. The tool looks for
Chrome where macOS puts it; `--chrome` gives another path.

GitHub Actions deploys the site to Vercel with `tool/build_site.dart`
(see "Build, hosting and telemetry" in `docs/architecture.md`). CI has no
GPU, so to ship the WebGL programs, copy `build/web/shader_programs.json`
to `web/` after recording it, and commit it.

`tool/measure_performance.dart` builds `bench/tour.dart`, which starts the
site and holds it on the Landing, and runs it in Chrome on this machine's
GPU, by default with the frame rate unlocked. It prints the start-up times
and the frame times of each segment of the tour. `--compiler js` measures
the JavaScript build, and `--help` lists the other options. It looks for
Chrome where macOS puts it; `--chrome` gives another path.
