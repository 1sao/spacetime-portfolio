# Architecture

## What the site is

A portfolio as one scrolling page over a live star system. A black hole sits
at the origin, and each section has a body that orbits it, except the last,
Credits, which frames the hole.

- The scene fills the screen and stays fixed. The page scrolls over it.
- The page starts with the **Landing**, which shows the whole system. Below
  it is the **reading screen**, with the text of every section.
- A **station** is a place where the camera stays: one for the Landing, and
  one for each section. The scroll offset picks the station. A **shot** is
  what the scene shows at one moment: the camera and the clocks.
- Two clocks move the system, and both can go back: orbit time moves the
  bodies along their orbits, and spin time turns them on their axes.
- Content comes first: the page works before the bodies load, and also if
  the scene fails to load.

## Layers

```
lib/
  content/     the sections, the contact email, the photo's path and the
               credits: data only
  cv/          the CV: its parts, the paths of its files and its loading
  space/       plain Dart: the clocks and the per-frame snapshot
    system/    the orbits, the bodies and their looks
    camera/    the camera, the projection and the vector math
    station/   the stations and how they frame their subjects
    scroll/    the script of stations over the scroll, and what changes a
               shot: transitions, arrival, drag, sway
  scene/       the frame loop, the clock and the scene's widget
    framing/   builds the scroll script from the screen and the page
    shots/     the providers of what changes a shot, and the highlight
    pixel_art/ the art colors, the art pixel grid, the crossfade, the sky
    render/    the hole's and the bodies' layers, and their loading
  ui/          the pages, the sections and their text, the Landing's body
               titles, the colors and the type
  demos/       the apps that run in drawn devices on the reading screen
  viewport/    the window's size, reduced motion, and if the app is resumed
  browser/     what differs between browsers
  telemetry/   analytics (Umami) and crash reports (Sentry)
  debug/       debug tools
  utils/       small helpers that are not about the site or the scene
shaders/       the layers, and the shaders that bake their textures
fonts/         the bundled fonts
images/        the pictures that the site shows
LICENSES/      the license texts of works by other authors
bench/, tool/  the performance tour, and the build, recording and upload tools
web/           the host page, and the scripts that run before the app
```

`space/`, `utils/` and `content/` are plain Dart: they import no Riverpod.
Of Flutter, `space/` and `utils/` import only `foundation`, and `content/`
imports none. So their tests need no widgets.

## Rules

1. **Compute each frame once.** One immutable snapshot per tick holds the
   camera, the clocks and the body positions. The shaders and every overlay
   read that snapshot, so overlays never drift from the scene. Its vectors
   are mutable, so nothing changes them in place.
2. **The shaders and the CPU projection change together.** `Camera` and the
   shaders start with the same straight rays, but only the shaders bend them
   near the hole. So the bending must not show farther than
   `holeLensingRadius` from the hole, and bodies with titles stay outside
   it. Shaders get the camera's directions from Dart, so the look-at math
   exists only once.
   Uniforms are set through typed classes, which check each name and type.
3. **Content is separate from looks.** A section's text is in its widget,
   and its id, title and descriptor are in `content/`. Its body's orbit and
   look are keyed by section id, so reordering the sections does not move
   the bodies.
4. **Camera and time behavior are unit-tested in pure Dart,** in `space/`,
   with no widgets.
5. **Never blend two art colors.** The scene is pixel art, and each layer has
   a few colors of its own. A blend gives a color that is not one of them.
   Blend the light or the density before the art color is picked. A
   crossfade replaces art pixels, a few at a time. One exception: in the
   WebAssembly build, on a screen with a pixel ratio below 2, a device pixel
   where two art pixels meet blends their colors. Without this, slow layers
   move in visible steps. The JavaScript build keeps the steps, because the
   blend needs an image of each layer in each frame, and that build copies
   each image from the GPU and back, which takes longer than the rest of the
   frame.

## Structure

- **Providers connect; plain Dart computes.** A provider reads its inputs
  and calls a constructor or a function. Each provider is at the top of
  its own file, with the types and functions that only it uses. A provider
  that only one widget class reads is private, below that widget. The
  provider of a `space/` type has a file of its own in `scene/`, except
  those of the bodies, in `lib/providers.dart`.
- **A description, then each frame.** Values that change with the layout,
  such as the stations, are immutable, and providers build them again. Each
  frame, the frame loop applies the scroll offset and the time to them. It
  is the only place where the scene's state changes.
- **A choice is a type.** A choice between layouts is an enum, or a sealed
  class with a factory, not a boolean. The page and the scene share the
  choices that `WidthClass` gives.
- **A class has one job.**
- **Vector math is in `space/camera/`,** as named functions. The station
  and scroll code has none of its own.
- **Measured values say so.** A value that a widget measures after layout,
  and that the scene reads, is a provider whose name starts with `measured`.

## Libraries and state

- **Two builds in one:** `flutter build web --wasm` compiles the site to
  WebAssembly, which starts sooner, and to JavaScript. Chromium browsers get
  WebAssembly, and Safari, Firefox and all browsers on iOS get JavaScript.
- **Packages:** `material_ui`, not the SDK's `flutter/material.dart`;
  `go_router`; `vector_math_64`; `pixelarticons` for the icons of the
  site's own links; and `forge2d` for the pile of logos, below 0.15,
  because later versions add a separate WebAssembly file to load.
- **Fonts:** all fonts are bundled, so no visit sends a request to Google.
  A glyph that they do not have shows as a box.
- **State:** Riverpod 3, without code generation. The sections, the router
  and settings such as the bodies are providers, so tests override them.
  Widgets with listeners or animation controllers use `flutter_hooks`.
- **Per-frame values are not Riverpod state.** A provider exposes them as a
  `ValueListenable`, and builds again only with the layout.
- **The scene stands still** while the app is not resumed: the window has no
  focus, or the tab is hidden. Code that still needs frames gives the clock
  a reason to tick (`SceneClock.addTickReason`).
- **Two window heights:** the scene uses the height with a phone's address
  bar hidden, and the page's layout the height with the bar shown. So
  nothing jumps when the bar moves. `web_address_bar`, which lets the bar
  hide, is off until it is tested on the live site.

## Routing

- The site is one page at `/`. A section is a URL fragment: `/#work`.
- The URL follows the section in view without adding history entries, and
  a link to `/#work` opens the page at Work. This is not built yet.
- `/licenses` and `/privacy` are pages over it. Any other path goes to `/`.
- URLs are paths, not Flutter web's default `/#/...`.

## Shaders

- **Each layer has a small shader of its own:** the sky, the hole and each
  kind of body. On Direct3D, the page freezes while a shader compiles, and
  one shader for everything takes many times longer to compile.
- **Limits of the shader language** (impellerc compiles to SkSL on the web):
  - Loop bounds are constants; use `if (i >= n) break;` for a variable count.
  - No `uint` and no bit operations.
  - A uniform array is read only at a constant or loop index, and an array
    cannot be a function argument.
  - Samplers are set by index on the web.
  - A `#define` name collides with any identifier of the same name.
  - On Direct3D, every pixel runs the code in an `if` that contains a loop
    with a texture read, also through a function call. Write no such `if`.

## Build, hosting and telemetry

- **Hosting:** GitHub Actions builds the site with `tool/build_site.dart`
  and deploys it to Vercel. Vercel builds nothing by itself.
- **Shader programs:** on Windows, `web/shader_precompiler.js` compiles the
  shaders before the app draws with them, from a recording of their WebGL
  source (`tool/record_shader_programs.dart`). CI has no GPU to record it,
  so commit it as `web/shader_programs.json`.
  Record it again after a change to the shaders or to Flutter's version,
  because an old recording compiles programs that the app does not use.
- **CV and portrait:** the CV's HTML and PDF and the owner's photo are in
  a public Vercel Blob store, and Vercel forwards `/cv/` and `/portrait/` to
  it. So a new CV or photo needs no commit and no deployment.
- **Umami and Sentry:** the site sends events to `/insights` and crash
  reports to `/tunnel`, and Vercel forwards them. Ad blockers stop many
  requests to the services' own addresses. The app does not load Sentry's
  JavaScript SDK, because its start would wait for one more script.
- **Readable stack traces:** Sentry reads source maps only for scripts. So
  `web/stub.dart.js` is an empty script with the WebAssembly build's map.

## Page text and accessibility

- **The text of every section is on the reading screen,** with headings, so
  screen readers and the keyboard need no scene. The scene is decorative.
- **To screen readers, an app demo is a picture** with one label. Its text
  is not selectable. Demos usually do not move, except in response to the
  visitor.
- **With reduced motion,** the camera, the bodies and the demos do not move
  by themselves, and every station change is a crossfade.
- **Search engines see almost no text,** because Flutter draws it on a
  canvas. A plain-HTML copy in `index.html` waits for
  <https://github.com/flutter/rfc/pull/35>: hidden text breaks the browser's
  find-in-page. It must say only what the site says, for every visitor
  alike, as Google's spam policies require.

## Credits

Each work by another author has its license text in `LICENSES/`, with the
work's name and address in the first lines, and an entry in
`lib/content/site_content.dart`. A test keeps the two in agreement.
The logos of the technologies have no entry: their notices are only in
`LICENSES/`.
