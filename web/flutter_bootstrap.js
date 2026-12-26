{{flutter_js}}
{{flutter_build_config}}

// Recover also when the script of the JavaScript build does not load. The
// loader's promise below does not fail then.
window.addEventListener('error', ({ target }) => {
  if (target instanceof HTMLScriptElement &&
      target.src.includes('/main.dart.')) {
    recoverStart();
  }
}, true);

_flutter.loader.load({
  config: {
    // Flutter downloads the fonts that it does not have from this path:
    // a font for a glyph that no bundled font has, and Roboto. The site
    // has no files there, so such a glyph shows as a box.
    fontFallbackBaseUrl: 'font-fallbacks/',
  },
}).catch((error) => {
  // Report the error as uncaught. Without this, telemetry.js does not see
  // it, because the error is caught here.
  reportError(error);
  recoverStart();
});

// Reloads the page once if the app's files do not load. A browser that
// restores an old tab can take the page from its cache, and that page names
// files that a later deploy removed. The reload gets the new page. If it
// fails too, the loading notice offers another reload.
function recoverStart() {
  const [navigation] = performance.getEntriesByType('navigation');
  // Without an entry, do not reload, because the page cannot tell if it
  // already did and could reload forever.
  if (navigation && navigation.type !== 'reload') {
    location.reload();
  } else {
    document.getElementById('loading-notice').classList.add('has-failed');
  }
}
