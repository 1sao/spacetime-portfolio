# Architecture

## What the site is

A portfolio as one scrolling page over a live star system. A black hole sits
at the origin, and each section has a body that orbits it, except the last,
Credits, which frames the hole.

- The scene fills the screen and stays fixed. The page scrolls over it.
- The page has two parts. The Landing, the first screen, shows the whole
  system. Below it, the reading screen, a panel that scrolls over the
  scene, has the text of every section. While the visitor reads a section,
  the scene frames its body.
- Two clocks move the system, and both can go back: orbit time moves the
  bodies along their orbits, and spin time turns them on their axes.
- Content comes first: the page works fully while the scene loads, or if it
  never does.

This document describes the design that the code is built toward. Today the
page has the intro (the owner's name, role and welcome line on the
Landing), the body titles, the reading screen, and the peek (the top of
the reading screen, under the Landing). The scroll moves the camera from
the Landing to each section's body and the hole, and sets the clocks (see
"Scroll"). The camera glides after the page, and a drag on the Landing
moves time. URL fragments do not yet move the scene.

## Rendering

- **One shader draws everything:** the sky, the hole, its disk and the
  bodies, in a single ray march, so the hole lenses and eclipses the bodies.
  The bending shows only near the hole. Inside a sphere around it, a ray
  follows a path baked once at load into a table, by how far from the hole
  the ray would pass. The shader looks for bodies along that path too, but
  only for bodies that come into the sphere. The hole pulls a ray only
  toward itself, so the path stays flat: in the plane through the hole
  and the straight ray. A body far from that plane can't be on the path,
  and the shader skips it. Separate layers cost more than twice as much,
  and on the web a layer cannot read what is under it.
- **The sky is baked:** it is the most costly part to work out, and it
  depends only on the direction. So it is taken once at a fixed set of
  directions, as many as the screen's pixels need, and the shader reads it
  from that image.
- **The scene is not drawn under the reading screen:** each opaque
  surface of the page (`OpaqueSurface`) gives its rectangle, without the
  rounded corners. The scene reads them each time it paints, after layout,
  and draws only the parts of the screen outside them. A soft scene also
  draws a small border into them, which its blur reads. While the scene
  stands still, the page can move over it with no new frame, so the scene
  is then drawn in full.
- **Framing:** in addition to its position and target, a camera has the
  point of the screen where its target lands, a roll and a focal length.
  `scene/framing/` gives these three for the scene's size. Material 3's
  window size classes set two choices, which the page uses too: the
  orientation of the Landing's navigation, and whether the sections are
  in a panel or on cards. Under 840 px wide, the Landing's line of bodies
  stands upright, with a quarter turn of roll.
  The page gives the Landing a floor a little above the top of the
  intro. The Landing's line moves up until
  the hole and the bodies are above the floor, but no higher than the top
  of the screen. The sky's set of directions is made for the shortest
  focal length of the framings, so that every star gets a pixel in every
  framing, and the sky is not baked again when the camera moves between
  framings.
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
    cannot be a function argument. So each body has its own uniforms.
  - Samplers are set by index on the web.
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
    station/   the places where the camera holds, and their framing
    scroll/    the script of holds and moves over the scroll, the
               routes between the stations, and the shot decorators
               that change the script's shot each frame
  scene/       the frame loop and its clock, the scene's widget and its
               softness, the page's scroll controller, and the shot
               decorators' providers
    framing/   the providers that build the scroll script from the
               screen's size and the page's measurements, one file
               each, with the framings they use
    render/    the shader wrapper with its typed uniform layout, its
               textures, the look of the hole and its light, and the
               parts of the screen that the page hides
  ui/          the page: the Landing, the reading screen, the colors and
               the type
    sections/  one widget for each section, with its text
    body_titles/
               the titles of the bodies on the Landing, and their leaders
    reading/   the pieces that the sections are built from: headings,
               entries, paragraphs, wells, links
  viewport/    the window's width and its width class, its height with
               the address bar shown and hidden, measured in the
               browser, where the reading panel lies, the
               reduced-motion setting, and whether the app is resumed
  debug/       debug tools, kept apart from the rest
  router.dart  the routes
  providers.dart
               providers for content/ and space/
  third_party_licenses.dart
               adds the licenses in LICENSES/ to Flutter's license page
shaders/       scene.frag, and the shaders that bake its textures
  include/     the files that they include
fonts/         the two bundled fonts
LICENSES/      the license texts of works by other authors, one file each,
               whose first line is the name of the work
bench/, tool/  the performance tour and its driver
```

`space/` and `content/` are plain Dart: they import no Riverpod. Of
Flutter, `space/` imports only `foundation`, for its listenables, and
`content/` imports none. So their tests need no widgets.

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
   - A render test draws the scene with flat placeholders and checks that
     the CPU projection lands on each body's pixels.
   - Uniforms are set through one typed layout class, which binds each
     uniform by name and checks its type, so a mismatch throws when the
     shader loads.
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
  its own file, with the types and functions that only it uses. `space/`
  imports no Riverpod, so the provider of a `space/` type, such as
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
  each scroll.
- **The scene stands still** while the app is not resumed: on the web,
  while the window has no focus or the tab is hidden. The clock stops.
  The clock ticks while one or more of its tick reasons are true. Each
  shot decorator gives one, made from its state and its inputs, which are
  listenables too. So a scroll in a window without focus, or a drag,
  starts the clock again while a decorator needs ticks.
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

The scroll offset sets the camera and the orbit time, so a scroll back up
shows the system as it was.

- **Stations.** The camera holds at a row of stations: the Landing, then
  one for each section. Between two holds it moves, while the next
  section comes up the view. Holds are short, so the camera nearly
  always moves while the page scrolls. A link to a section lands while
  its station holds.
- **What each station frames.** The Landing shows the whole system.
  Beside the reading panel, a body's station shows its body, with part
  of the hole behind it at the panel's edge. On phones it shows the body
  in the gap above the section's card, and the body scrolls with the
  gap. Credits frames the hole.
- **Moves** go around the hole and keep it in view.
- **Time.** While a station holds, the orbit time runs on slowly with the
  scroll; during a move, it runs on by a fixed amount. Spin time also
  runs with the seconds, so a visitor who waits sees the bodies turn.
- **Shots.** The script gives a shot for each scroll offset: the clocks,
  the cue and the camera. Each frame, the frame loop passes the shot at
  the page's offset through a list of shot decorators, in order. Each
  decorator keeps its state across layout changes, and gets the
  functions that read its inputs, such as the page's offset or the
  reduced-motion setting, when it is made.
- **Glide.** The first decorator keeps its own offset on the script,
  which drifts after the page while it scrolls and settles on it when it
  stops. So a fast scroll does not swing the camera through each station
  on the way. A scroll animation of the site's own, such as after a
  click on the peek, says where it ends, and the glide goes there at
  once.
- **Mouse wheel.** Each notch eases the page to its new offset, as a
  browser does. A trackpad moves the page directly.
- **Drag.** While the page is at its top, a press or a drag on the
  Landing's sky runs the clocks on and turns the camera about the hole;
  on release, both run back.
- **Wobble.** Away from the Landing, the camera sways slowly about its
  target.
- **Cursor follow.** On the Landing, the camera turns a little toward the
  mouse cursor. The page reports the cursor's position; a touch does not
  move it.
- **Arrival.** Once the scene is ready, the camera and the bodies arrive
  at the Landing.
- **Highlight spin.** A hover on a body or its title, or the focus on its
  title, highlights the body, and it spins. Its spin time then differs
  from the one that the hole and the other bodies share.

## Routing

- The site is one page at `/`. A section is a URL fragment: `/#work`.
- The URL follows the section in view without adding history entries. A
  link to `/#work` opens the page at Work.
- Any other path goes to `/`. go_router handles the routes, so pages can
  be added later.
- URLs are paths, not Flutter web's default `/#/...`; the URL strategy
  keeps the fragment.

## Web: link previews and page text

Flutter web draws text on a canvas, so search engines and link previews see
almost none of the site's words.

- **Link previews:** `web/index.html` has a `<title>`, a description and
  Open Graph tags. `App.title` repeats the `<title>`. Tests keep the tags,
  the manifest, the title and the background color in agreement.
- **Page text:** a plain-HTML copy of the text in `index.html` waits for
  <https://github.com/flutter/rfc/pull/35>: hidden text breaks the browser's
  find-in-page. Any such text says only what the site says, for every
  visitor alike, as Google's spam policies require.

## Accessibility, motion and quality

- **Reduced motion** (`MediaQuery.disableAnimations`): no arrival, no
  drift, no sway and no highlight spin, and the camera follows the page at
  once instead of gliding.
- **All the site's text is on the reading screen,** as text with real
  headings, so screen readers and the keyboard reach all of it without the
  scene. Body titles are real, focusable links. The scene is decorative.
- **The reading screen's text is selectable,** as on a web page, except
  in device wells: a mock is a picture of an app. While the Landing shows,
  a layer over the reading screen takes the pointer, so a click on the
  peek goes to About and a drag selects nothing.
- **Quality tiers,** picked at start-up from the device and a short timing
  of the first frames: render resolution, frame rate, and lensing or a
  cheaper shader.

## Credits

The site uses these works by other authors. Each one's license text is in
`LICENSES/`, and the site adds it to Flutter's license page
(`lib/third_party_licenses.dart`). The Credits section lists them from
`lib/content/site_content.dart`, and a test keeps that list and
`LICENSES/` in agreement.

- **Star Nest** by Pablo Román Andrioli (Kali), with a noise clamp by
  Beibei Wang and Huw Bowles: the sky.
  <https://www.shadertoy.com/view/XlfGRj> and
  <https://www.shadertoy.com/view/XllGzN>, MIT.
- **Planet Shader** by mrange: the banded and ringed planets.
  <https://www.shadertoy.com/view/3d2fDw>, CC0.
- **Kepler 256o** by otaviogood: the planets with land and oceans.
  <https://www.shadertoy.com/view/XsjGRd>, CC0.
- **Hash without Sine** by Dave Hoskins: the noise in the planets'
  textures. <https://www.shadertoy.com/view/4djSRW>, MIT.
- **Black Hole** by nethe550: the hole, its disk and its jets.
  <https://www.shadertoy.com/view/tXsGR2>, MIT.
- **webgl-noise** by Ian McEwan (Ashima Arts): the noise in the disk's
  pattern. <https://github.com/ashima/webgl-noise>, MIT.
- **Saira** by the Saira Project Authors (Omnibus-Type): names and
  labels. <https://github.com/Omnibus-Type/Saira>, SIL OFL 1.1.
- **Atkinson Hyperlegible Next** by the Atkinson Hyperlegible Next
  Project Authors: reading text.
  <https://github.com/googlefonts/atkinson-hyperlegible-next>, SIL OFL 1.1.
