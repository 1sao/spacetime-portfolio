import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Starts the host page's loading notice's exit, then removes the notice
/// when the exit ends. The page's style chooses the exit.
void removeLoadingNotice() {
  final notice = web.document.getElementById('loading-notice');
  if (notice == null) return;
  notice.addEventListener(
    'animationend',
    ((web.Event event) {
      // Ignore the end of a tile's animation.
      if (event.target == notice) notice.remove();
    }).toJS,
  );
  // Start on a new frame. Firefox starts an animation at the time of the
  // previous frame. After a long frame that time is old, so the exit can end
  // instantly.
  web.window.requestAnimationFrame(
    ((num _) => notice.classList.add('is-leaving')).toJS,
  );
}
