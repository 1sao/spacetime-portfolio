{{flutter_js}}
{{flutter_build_config}}

// Get the notice now, because the app removes it when it starts, and a later
// failure shows it again.
const loadingNotice = document.getElementById('loading-notice');

// Recover when the script of the JavaScript build does not load. The listener
// for rejections below misses that, because it only fires an error event.
window.addEventListener('error', ({ target }) => {
  if (target instanceof HTMLScriptElement &&
      target.src.includes('/main.dart.')) {
    reloadOrOfferReload();
  }
}, true);

// Recover when a promise rejects before Flutter adds its view to the page. Not a
// `catch` on `load`, because its promise never settles when the renderer's
// WebAssembly does not load, and does not reject when the engine fails to start.
window.addEventListener('unhandledrejection', () => {
  if (!document.querySelector('flutter-view')) reloadOrOfferReload();
});

// Recover when the browser loses the WebGL context in the middle of a frame.
// Without this, the page freezes, because Flutter waits for that frame forever.
window.addEventListener('error', ({ message }) => {
  if (message?.includes('WebGL context is lost')) reloadOrOfferReload();
});

_flutter.loader.load({
  config: {
    // Flutter downloads the fonts that it does not have from this path:
    // a font for a glyph that no bundled font has, and Roboto. The site
    // has no files there, so such a glyph shows as a box.
    fontFallbackBaseUrl: 'font-fallbacks/',
  },
});

// Reloads the page, because a page from an old tab can name files that a later
// deploy removed. If this page comes from a reload, shows the notice with a
// reload button instead, so that the page does not reload forever.
function reloadOrOfferReload() {
  const [navigation] = performance.getEntriesByType('navigation');
  // Without an entry, do not reload, because the page cannot tell if it
  // already did.
  if (navigation && navigation.type !== 'reload') {
    location.reload();
  } else {
    loadingNotice.classList.remove('is-hidden');
    loadingNotice.classList.add('offers-reload');
    document.body.append(loadingNotice);
  }
}
