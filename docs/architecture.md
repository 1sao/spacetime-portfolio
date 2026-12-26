# Architecture

## What the site is

A portfolio as one scrolling page over a live star system. A black hole sits
at the origin, and each section has a body that orbits it, except the last,
Credits, which frames the hole.

- The scene fills the screen and stays fixed. The page scrolls over it.
- The page has two parts. The Landing, two thirds of the window high,
  shows the whole system. Below it, the reading screen scrolls over the
  scene, with the text of every section in a panel or on cards. While the
  visitor reads a section, the scene frames its body.
- Two clocks move the system, and both can go back: orbit time moves the
  bodies along their orbits, and spin time turns them on their axes.
- Content comes first: the page works fully while the scene loads, or if it
  never does.

This document describes the design that the code is built toward. URL
fragments do not yet move the scene.

## Rendering

- **Layers draw the scene:** one shader draws the sky: the nebula and the
  stars. A second draws the hole and its disk over them. Only the hole's
  shadow and its bright gas hide the sky. Then another shader draws each
  body, the farthest first. The shaders are small, so they compile fast.
  One shader for everything takes many times longer to compile on
  Direct3D.
- **Pixel art:** the scene is drawn as pixel art. An art pixel is a square
  of one color, a few logical pixels across. Each layer has a few colors
  of its own, its art colors, in ramps from shadow to light. Each layer is
  drawn small, with one pixel for each art pixel, and then grows to the
  screen (`scene/pixel_art/`). A table for the hole's layer and one for
  each body, computed at load, give a shader the art color of any color in
  one read. The nebula needs no table: its tones are art colors already.
  The hole and each body snap to the screen's grid of art pixels: each is
  drawn with its center in the middle of an art pixel, and then moved to its
  center's exact place. The sky snaps the same way to its panorama. Without
  this, each small move changes a few of a layer's art pixels, so the layer
  shimmers as the page scrolls.
- **A crossfade draws two frames,** each with its own shaders: Skwasm
  changes the uniforms of a shader that has already drawn. The new frame's
  art pixels replace the old frame's, a few at a time. It does not mix the
  two frames, because a mix of two art colors is not an art color.
- **The hole bends the light:** the bending shows only near the hole. Inside
  a sphere around it, a ray follows a path baked once at load into a table,
  by how far from the hole the ray would pass. A body's shader looks for the
  body along that path too, if the body comes into the sphere. The hole
  pulls a ray only toward itself, so the path stays flat: in the plane
  through the hole and the straight ray. A body far from that plane can't
  be on the path, and the shader skips it.
- **A body covers all of the hole's light where it is drawn.** So on bent
  rays, its shader adds again the part of that light that is in front of
  it.
- **Compiling on Windows:** on Direct3D, the page freezes while a shader
  compiles as it first draws. So `web/shader_precompiler.js` compiles all the
  programs in the background, in a WebGL context of its own, from a
  recording of their text (`tool/record_shader_programs.dart`). The
  browser's cache then gives them to the app. The scene starts with the hole
  alone, and adds the bodies when their shaders are compiled. The arrival
  waits for them.
- **The nebula is made at load:** it depends only on the direction. So it is
  worked out once, into an image with one pixel for each of a fixed set of
  directions. A shader bakes the image. Each pixel holds a density and a
  warmth. The density comes from large clouds of smooth noise, with round
  puffs in and near them. The warmth picks the cold or the warm ramp, one for
  each puff, so that no puff is cut in two. Where puffs overlap, a random
  order puts one in front, and it keeps its warmth up to its round edge. The
  sky's layer blends the density and the warmth of the nearest pixels, and
  then cuts the density into a tone of the ramp. It does not blend colors,
  because a blend of two art colors can match a third one, which shows as a
  speck. The stars read the density at their middles: denser clouds have more
  stars, and the large stars gather there.
- **The scene is not drawn under the reading screen:** each opaque
  surface of the page (`OpaqueSurface`) gives its rectangle, without the
  rounded corners. The scene reads them each time it paints, after layout.
  It draws the parts of the screen outside them, and one art pixel into
  each, so that no gap shows at their edges. While the window has no focus
  or the tab is hidden, the scene stands still, and the page can move over
  it with no new frame. So the scene is then drawn in full.
- **Framing:** in addition to its position and target, a camera has the
  point of the screen where its target lands, a roll and a focal length.
  `scene/framing/` gives these three for the scene's size. Material 3's
  window size classes set two choices, which the page uses too: the
  orientation of the Landing's navigation, and whether the sections are
  in a panel or on cards. Under 840 px wide, the Landing's line of bodies
  stands upright, with a quarter turn of roll.
  The Landing has a floor a little above the top of the reading screen.
  The Landing's line moves up until the hole and the bodies are above the
  floor, but no higher than the top of the screen. Where the stars are,
  and how many there are, depend on a focal length of their own. The
  window size class sets it too, so the sky keeps its stars when the
  camera moves between framings, or when the window's size changes within
  a class.
- **Overlays are Flutter widgets,** such as the body titles and their
  leaders, placed by the CPU projection. It does not bend rays: the design
  keeps the bodies that have titles out of the region where the hole's
  bending shows, and a test checks this.
- **Body titles:** a leader goes from each body up at 45° to the corner
  of its title. The title is a link to its section. Where the titles lie
  is a choice by the window's size: in one row above the bodies, or each
  beside its body in the column. The titles show while the bodies are
  lined up, at orbit time 0, and fade out as the orbit time goes from it.
- **Shader language limits** (impellerc compiles to SkSL on the web):
  - Loop bounds are constants; use `if (i >= n) break;` for a variable count.
  - No `uint` and no bit operations.
  - A uniform array is read only at a constant or loop index, and an array
    cannot be a function argument.
  - Samplers are set by index on the web.
  - On Direct3D, every pixel runs the code in an `if` that contains a loop
    with a texture read, also if the loop is in a function that the `if`
    calls. So the scene's shaders have no such `if`.
  - A `#define` name collides with any identifier of the same name.

## Layers

```
lib/
  content/     the sections' ids, titles and descriptors, and the credits:
               data only
  space/       plain Dart: the two clocks, the per-frame snapshot
    system/    the system: orbits, bodies and their looks
    camera/    the camera, projection and pick, and the vector math
               of aiming and turning it
    station/   the places where the camera stays, and their framing
    scroll/    the script of stations over the scroll, the transitions
               between them, and the shot decorators
  scene/       the frame loop and its clock, the scene's widget, the
               page's scroll controller, whether the visitor reads, and
               the removal of the host page's loading notice
    shots/     the shot decorators' providers, and what the visitor
               points at
    framing/   the providers that build the scroll script from the
               screen's size and the page's measurements, one file
               each, with the framings they use
    pixel_art/ the art colors, the drawing of each layer small and its
               growth to the screen, the crossfade and the letters of the
               body titles
      sky/     the nebula's textures, their ramps and seed, the sky's
               panorama, the stars and the sky's layer
    render/    the renderers, the look of the hole and the light on the
               bodies, and the parts of the screen that the page hides
      loading/ the scene's detail, its textures, the compiling of its
               shaders before they first draw, and whether the scene is
               shown
      shader/  the typed uniform layouts, the samplers and the image
               helpers that the shaders share
      hole/    the hole's layer, its uniforms and its textures
      bodies/  the bodies' layers, their uniforms, light and textures
  ui/          the site's page (the Landing and the reading screen), the
               license and privacy pages, the colors and the type
    sections/  one widget for each section, with its text
    body_titles/
               the titles of the bodies on the Landing, and their leaders
    reading/   the pieces that the sections are built from: headings,
               entries, paragraphs, links
      app_demo/
               an app demo on the reading screen: its drawn device, its
               size and place in the entry, the control and the note under
               it, when it builds, and how it shares the scroll with the
               page
  demos/       the apps that run in devices on the reading screen, one
               folder each, and Android's bars and scrolling
  viewport/    the window's width and its width class, its height with
               the address bar shown and hidden, measured in the
               browser, where the reading panel lies, the
               reduced-motion setting, and whether the app is resumed
  browser/     whether WebKit draws the page, and whether the browser
               is Firefox. It also sends `resize` in WebKit when the
               device pixel ratio changes
  telemetry/   the events that Umami counts, how long each part of the
               page shows, and Sentry's crash reports
  debug/       debug tools, kept apart from the rest
  utils/       small helpers that are not about the site or the scene
  router.dart  the routes
  providers.dart
               providers for content/ and space/
  third_party_licenses.dart
               adds the licenses in LICENSES/ to Flutter's license page
shaders/       the layers, and the shaders that bake their textures
  include/     the files that they include
    sky/       the sky's cube faces, panorama, image and stars
fonts/         the two bundled fonts
images/        the owner's photo, cut out, the picture of the scene's sky
               behind it, and the photo that an app demo shows
LICENSES/      the license texts of works by other authors, one file each,
               whose first line is the name of the work
bench/, tool/  the performance tour and its driver, the recorder of the
               WebGL programs, the site's build for Vercel, and the
               check that the build starts
web/           the host page, the script that compiles those programs,
               the scripts that start Umami and catch early errors, their
               config, and the stub that names the WebAssembly source map
```

`space/`, `utils/` and `content/` are plain Dart: they import no Riverpod.
Of Flutter, `space/` and `utils/` import only `foundation`, for their
listenables, and `content/` imports none. So their tests need no widgets.

## Rules

1. **Compute each frame once.** One immutable snapshot per tick holds the
   camera, the clocks and the body positions. The shader's uniforms and
   every overlay read that same snapshot, so overlays never drift from the
   scene. Its `vector_math` vectors are mutable, so nothing changes them in
   place.
2. **The shader and the CPU projection change together.**
   - `Camera.rayThrough` and `Camera.project` use the same straight rays
     as the shader. The shader's bending must not show farther than
     `holeLensingRadius` from the hole.
   - A render test draws bodies of one color each and checks that the CPU
     projection lands on each body's pixels.
   - Uniforms are set through typed layout classes, one for each concern,
     such as `CameraUniforms`. They bind each uniform by name and check its
     type, so a mismatch throws when the shader loads.
   - The shader gets the camera's position, directions, focal length and
     target pixel from Dart, so the look-at math and the roll exist only
     once.
3. **Content is separate from looks.** A section's text is in its widget,
   and its id, title and descriptor are in `content/`. Where its body
   orbits and how it is drawn are settings, keyed by section id, so
   reordering the sections does not move the bodies.
4. **Camera and time behavior are unit-tested in pure Dart,** in `space/`,
   with no widgets.

## Structure

- **Providers connect; plain Dart computes.** A provider reads its inputs
  and calls a constructor or a function. Each provider is at the top of
  its own file, with the types and functions that only it uses. The
  exception is a provider that only one widget class reads: it is
  private, below that widget in the widget's file. `space/` imports no
  Riverpod, so the provider of a `space/` type, such as
  `scrollScriptProvider`, has a file of its own in `scene/`.
- **A description, then each frame.** Values that change with the
  layout, such as the stations and the scroll script, are immutable.
  Providers build them again when the layout changes. Each frame, the
  frame loop applies the scroll offset and the time to them. The frame
  loop is the only place where the scene's state changes.
- **A choice is a type.** A choice between layouts is an enum, or a
  sealed class with a factory, not a boolean. The width class gives the
  choices that the page and the scene share: `sectionLayout` and
  `landingNavigationOrientation`.
- **A class has one job.** `SectionFraming` gives where each section's
  station shows its subject; `sectionStationsFor` builds the stations.
- **Vector math is in `space/camera/`,** as named functions. The station
  and scroll code calls them, and has no vector math of its own.
- **Measured values say so.** A value that a widget measures after
  layout, and that the scene reads, is a provider whose name starts with
  `measured`.

## Libraries and state

- **The build:** `flutter build web --wasm` compiles the site twice: to
  WebAssembly, drawn by skwasm, and to JavaScript, drawn by CanvasKit.
  Flutter's loader picks one in the browser. Chromium browsers, such as
  Chrome and Edge, get WebAssembly, which starts sooner
  (`tool/measure_performance.dart` measures both). Safari (and so every
  browser on iOS), Firefox and browsers without WasmGC or WebGL get
  JavaScript, as Flutter sets by default. Skwasm draws on a thread of its
  own only if the page is cross-origin isolated, for example when the
  host sends `Cross-Origin-Opener-Policy: same-origin` and
  `Cross-Origin-Embedder-Policy: require-corp`; otherwise it draws on the
  page's thread.
- **Widgets:** `package:material_ui`, not the SDK's `flutter/material.dart`.
  go_router 18 is built on it.
- **Fonts:** Saira and Atkinson Hyperlegible Next are bundled, and Flutter
  web loads them before the first frame. No font comes from another host.
  Flutter web downloads the fonts that it does not have from
  `fontFallbackBaseUrl`: Roboto, which it uses for text whose family is
  missing, and a font for each glyph that no bundled font has.
  `web/flutter_bootstrap.js` points that address to a path on this site
  that has no fonts, so such a glyph shows as a box. `pubspec.yaml` also
  names Atkinson `Roboto`, so Flutter does not look for Roboto.
- **State:** Riverpod 3, without code generation. The sections, the router
  and settings such as the bodies are providers, so tests override them.
  A widget that needs listeners or animation controllers uses
  `flutter_hooks`, through `hooks_riverpod`'s `HookConsumerWidget`. The
  type styles are a `ThemeExtension` in the theme.
- **Per-frame values are not Riverpod state.** The clock's provider owns
  the ticker and exposes the time as a `ValueListenable`, which runs on
  when the layout changes. The frame's provider builds again with the
  layout, and exposes a `ValueListenable<FrameSnapshot>` that painters
  repaint from. It reads the scroll offset directly at each tick and at
  each scroll. Beside what moves, a frame carries its `FrameConfig`:
  whether the hole and the bodies keep their pixels as the camera moves.
  The clock also counts the steps of the stars' twinkle animation, which
  both frames of a crossfade share.
- **The scene stands still** while the app is not resumed: on the web,
  while the window has no focus or the tab is hidden. The clock stops.
  The clock ticks while one or more of its tick reasons are true. Each
  shot decorator gives one, made from its state and its inputs, which are
  listenables too. So a scroll in a window without focus, or a drag,
  starts the clock again while a decorator needs ticks. A hover or a
  focus highlights a body only while the app is resumed, and a drag ends
  when the app stops being resumed.
- **The reading screen measures itself** after it builds and whenever
  the page height changes, and gives the scene its sections' scroll
  offsets and the page's largest scroll offset, as with the address bar
  hidden, so the stations stay put when the bar moves.
- **The address bar hides on phones.** `web_address_bar` lets a phone's
  browser hide its address bar as the page scrolls, so the window's height
  changes during a scroll. The scene is as tall as the window with the bar
  hidden (CSS `lvh`), and the page's layout, such as the Landing's height,
  uses the window's height with the bar shown (`svh`). Neither changes
  when the bar moves, so the layout does not jump during a scroll.
  The package is off until it is tested on the live site over HTTPS.
- **Vectors:** `vector_math_64`. Azimuth 0 points along +z. A camera that
  does not roll has forward × world up as its right; a roll turns right and
  up about forward.

## Scroll

The scroll offset picks the station that the scene shows: the Landing,
then one for each section. Each station shows a still view over its own
range of the scroll, and the ranges meet end to end.

- **Where the station changes.** The Landing's station ends after a short
  scroll: a tenth of the view's height. In the panel, the scene moves on to
  the next section soon after that section's heading comes into view. With
  cards, it moves on halfway down the current card. A tall card then covers
  most of the scene, so the change hardly shows.
- **What each station frames.** The Landing shows the whole system. A
  section's station shows its body: beside the panel, with part of the
  hole at the panel's edge; on cards, in the gap above the card. Credits
  frames the hole.
- **Station change.** Between a still view and the Landing, the camera
  flies around the hole. Every other change, and every change with
  reduced motion, is a crossfade. Both turn back if the visitor does.
- **Shot decorators.** The script gives a shot for each scroll offset.
  Each frame, decorators change it in order: the line-up of the bodies in
  the arrival at the Landing, the station change, the drag on the
  Landing's sky, a slow sway away from the Landing, a small turn toward
  the cursor on the Landing, the camera's tilt down in the arrival, and
  the spin of a highlighted body.
- **Reading.** When the Landing does not show and the page has not
  scrolled for a moment, the camera's sway stops, and so does the spin of
  the bodies and of the disk. The stars twinkle more slowly.
- **Mouse wheel.** Each notch eases the page to its new offset. A
  trackpad moves the page directly. A wheel transaction (the wheel events
  of one gesture) that starts on the page stays on the page: while it goes
  on, an app demo takes no pointer events, so a device that slides under
  the pointer does not catch the page's scroll.

## App demos

- **An app demo is an app in a drawn Android device,** laid out at the
  device's real screen size and scaled down. On large windows a phone
  shows beside its entry's text; otherwise, and always for the tablet,
  between the heading and the text.
- **A demo can play one short animation,** once per page load, when the
  visitor has seen the device (`useHasBeenSeen`). A button in the demo can
  play it again. Nothing else in a demo moves by itself but the clock.
- **A demo can have a control,** which shows under the device
  (`AppDemo.control`). In the loyalty demo, it is a tuning scale on which
  the visitor picks the brand.
- **The demos build after the page's first frame,** one per frame, so
  they do not delay the first paint. Until its turn, a device's screen is
  blank, and the device's size does not change when the demo builds.
- **A drag on a demo with a list scrolls the list first.** When the
  demo's main list reaches either end, the rest of the drag scrolls the
  page. Without this, a device that fills most of a phone's window would
  trap the page. A fling goes on to the page only if the list was at that
  end before the drag, so a fling through the list stops at its end.

## Routing

- The site is one page at `/`. A section is a URL fragment: `/#work`.
- The URL follows the section in view without adding history entries. A
  link to `/#work` opens the page at Work.
- `/licenses` is Flutter's license page, and `/privacy` says what the
  site collects. The Credits section links to both.
- Any other path goes to `/`. go_router handles the routes, so pages can
  be added later.
- URLs are paths, not Flutter web's default `/#/...`; the URL strategy
  keeps the fragment.

## Web: link previews and page text

Flutter web draws text on a canvas, so search engines and link previews see
almost none of the site's words.

- **Link previews:** `web/index.html` has a `<title>`, a description and
  Open Graph tags. `App.title` repeats the `<title>`. Tests keep the tags,
  the title and the background color in agreement.
- **Page text:** a plain-HTML copy of the text in `index.html` waits for
  <https://github.com/flutter/rfc/pull/35>: hidden text breaks the browser's
  find-in-page. Any such text says only what the site says, for every
  visitor alike, as Google's spam policies require.

## Build, hosting and telemetry

- **Build:** `.github/workflows/site.yml` checks each push to `main` and
  each pull request. A push to `main` deploys the site to Vercel, and a
  pull request from this repository gets a preview, unless Dependabot
  opened it.
  `tool/build_site.dart` builds the WebAssembly app, uploads its source
  maps to Sentry, and writes `.vercel/output`: the files, the
  cross-origin isolation headers that skwasm needs, and the forwards
  below. Vercel builds nothing and deploys nothing from Git by itself.
- **File names and caching:** the build puts a hash of its content in the
  name of each of the app's files (`--web-content-hash`), and browsers keep
  these files. Without the hash, a browser that restores an old tab after a
  deploy can take some of the app's files from its cache and the rest from
  the new build, and the app does not start.
- **A stuck site:** when Flutter does not start, or the browser loses the
  WebGL context in the middle of a frame, `web/flutter_bootstrap.js` reloads
  the page once. If that does not help, or the page is still loading after 30
  seconds in a visible tab, the loading notice offers a reload. Before each
  deploy, `tool/check_start.dart` checks this and a normal start in Chrome.
- **Config:** the build overwrites its copy of `web/telemetry_config.js`
  with the Sentry DSN and the Umami website ID. The committed file sets
  `null`, so in development and tests nothing is reported. Previews
  report crashes but no visits.
- **Umami:** `web/telemetry.js` loads Umami's script from
  `/insights/script.js`, and Umami sends to `/insights/api/send`. Vercel
  forwards both to Umami, so a blocker that stops requests to Umami's
  domain does not stop these. With an event, Vercel passes on the
  visitor's address and country, because Umami would otherwise take
  them from Vercel's server. The app reports its events through
  `analyticsProvider`, and does nothing when Umami did not load. A part
  of the page counts only while no other page, such as `/privacy`,
  covers it.
- **Sentry:** the app uses `sentry_flutter` without Sentry's JavaScript
  SDK. It sends reports to `/tunnel`, which Vercel forwards to Sentry's
  ingest. Until the app starts, `web/telemetry.js` keeps the errors it
  catches for the app. If the app has not taken them after 30 s, or when
  the page closes, the script sends them itself.
- **Readable stack traces:** Sentry reads source maps only for scripts,
  so `web/stub.dart.js` is an empty script whose source map is the
  WebAssembly build's map, and `SourceMapFrames` names the stub as the file
  of WebAssembly frames.
- **Shader programs:** CI has no GPU to record `shader_programs.json`, so
  the build takes a recording committed as `web/shader_programs.json`.
  Without one, a first visit from Windows freezes while the shaders
  compile. Record it again after a change to the shaders or to Flutter's
  version, because an old recording compiles programs that the app does
  not use.

## Accessibility and motion

- **Reduced motion** (`MediaQuery.disableAnimations`): no arrival, no
  drift, no sway, no highlight spin and no animation in an app demo,
  every station change is a crossfade, and the sky behind the owner's
  photo scrolls with the photo.
- **All the site's text is on the reading screen,** as text with real
  headings, so screen readers and the keyboard reach all of it without the
  scene. Body titles are real, focusable links. The scene is decorative.
- **The reading screen's text is selectable,** as on a web page, except
  in app demos: a demo is a picture of an app. Screen readers read one
  label for each demo, and keyboard focus skips its buttons, which change
  nothing outside the demo. While the Landing shows, a layer over the
  reading screen takes the pointer, so a click there scrolls to About and a
  drag selects nothing.

## Credits

The site uses these works by other authors. Each one's license text is in
`LICENSES/`, and the site adds it to Flutter's license page
(`lib/third_party_licenses.dart`). The Credits section lists them from
`lib/content/site_content.dart`, and a test keeps that list and
`LICENSES/` in agreement.

- **Planet Shader** by mrange: the ringed planets.
  <https://www.shadertoy.com/view/3d2fDw>, CC0.
- **Kepler 256o** by otaviogood: the planets with land and oceans.
  <https://www.shadertoy.com/view/XsjGRd>, CC0.
- **Hash without Sine** by Dave Hoskins: the noise in the planets'
  textures and in the sky. <https://www.shadertoy.com/view/4djSRW>, MIT.
- **Black Hole** by nethe550: the hole and its disk.
  <https://www.shadertoy.com/view/tXsGR2>, MIT.
- **webgl-noise** by Ian McEwan (Ashima Arts): the noise in the disk's
  pattern. <https://github.com/ashima/webgl-noise>, MIT.
- **Pixel Planet Generator** by Deep-Fold: the site's icon.
  <https://deep-fold.itch.io/pixel-planet-generator>, MIT.
- **Valles Marineris** by NASA/JPL/USGS: the wallpaper on the truck
  tablet. <https://images.nasa.gov/details/PIA00422>, NASA media usage
  guidelines.
- **Saira** by the Saira Project Authors (Omnibus-Type): names and
  labels. <https://github.com/Omnibus-Type/Saira>, SIL OFL 1.1.
- **Atkinson Hyperlegible Next** by the Atkinson Hyperlegible Next
  Project Authors: reading text.
  <https://github.com/googlefonts/atkinson-hyperlegible-next>, SIL OFL 1.1.
