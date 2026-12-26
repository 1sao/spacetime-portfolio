# spacetime_portfolio

A portfolio as one scrolling page over a live star system, in Flutter web.

Read `docs/architecture.md` before changing code. Its "Rules",
"Structure", "Libraries and state" and "Routing" sections are binding.

Change that doc only when a layer, a rule, a library or an outside service
is added, changed or removed, or for a decision that the code cannot
explain. Leave out how a feature behaves and how a class works: the code
shows them.

## Conventions

- A boolean variable, field or getter reads as a yes-or-no question, with
  a verb such as `is`, `has` or `can`: `isResumed`, not `resumed`. This is
  Effective Dart's "non-imperative verb phrase". A named boolean parameter
  may drop the verb, as Effective Dart suggests: `paused: false`.
- One name for each concept, across types, providers, files and tests:
  `Station`, `landingStationProvider`, `station.dart`. Do not reuse a
  name that Flutter or a package in use exports: `Range`, not `Interval`.
- A choice between variants is an enum or a sealed class, named for what
  it chooses (`SectionLayout.panel`), not a boolean (`hasLandingColumn`).
- A name says if a value is a maximum or a minimum
  (`_minMoveInViewHeights`). Values that go together have names of one
  pattern: `_holdScrollTimePerViewHeight` and `_moveScrollTime`.
- A parameter that callers must think about is required. Give a default
  only to a value that nearly every caller wants.
- A private helper that works on one value is a member of a private
  extension on that value's type: `url.isListView`, not `_isListView(url)`.
- Use a dot shorthand where the context type gives the class:
  `clipBehavior: .antiAlias`, `padding: const .symmetric(horizontal: 16)`,
  `case .phone:`, `device == .phone`. Write the class where nothing gives
  the type (`final pose = DevicePose.of(...)`), and for an unnamed
  constructor (`Size(360, 780)`, not `.new(360, 780)`).
- Code documents itself: names say what a value, a type or a function is,
  and the code says how. Fix an unclear name (`licenseName`, not
  `license`) before you write a comment for it.
- Comments say why, from one senior engineer to another. Use them only
  where a complex block of logic, or code that would surprise a senior
  Flutter engineer, needs it. Do not record requirements or design
  decisions in comments.
- A comment starts with what the code does, in the imperative, so it does
  not read as the default behavior. Then it says why, with a word that
  names the link ("Without this", "because"): "Over a working link, defer
  to the detector's hand cursor. Without this, the Text shows the text
  cursor, as every Text in a selection area does." Leave the how to the
  code.
- A comment names things as the code nearby names them (`SitePage`, "the
  detector above"), not with a description that fits more than one thing
  ("the site's page") or a role the reader must match ("the link's
  cursor"). It says what the user sees ("shows the text cursor"), not the
  framework's internal rule ("the innermost cursor wins"), unless only
  that rule explains it.
- When the code picks between values, the comment covers each choice, or
  says what the condition means ("over a working link").
- A comment does not describe how another file works. It states the fact
  that this code relies on, in terms that stay true when that file
  changes: "The notice covers the wait for the scene", not "SceneView
  removes it".
- A comment is one or two lines. Only a comment that says why the code
  does not use the obvious approach can be longer.
- Document classes rather than fields, variables or providers. A class
  with a general name (`Section`, `Credit`) gets a short doc on its
  purpose; a specific name (`StorePin`) needs none. A field gets a doc
  only if its meaning is not clear from its name (`landingFloor`).
- Keep a workaround in one file, with its reason next to it.
- Complex graphics code can have short comments on what it does.
- A doc stands alone: it does not lean on the doc above it. It defines
  its terms and units, and for a limit it says what happens past it.
- Comments describe the code as it is now. Use ASD-STE100.

## Commands

```sh
flutter analyze
dart format --set-exit-if-changed .
flutter test
flutter run -d web-server --web-port 8080
dart run tool/measure_performance.dart   # frame times in Chrome; macOS only
```
