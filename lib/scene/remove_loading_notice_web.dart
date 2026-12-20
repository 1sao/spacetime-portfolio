import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Starts the host page's loading notice's exit, then removes the notice
/// when the exit ends and calls [onRemoved]. The page's style chooses the
/// exit.
void removeLoadingNotice({void Function()? onRemoved}) {
  final notice = web.document.getElementById('loading-notice');
  if (notice == null) {
    // Call it later, as when the notice leaves, and not while a widget
    // builds.
    if (onRemoved != null) scheduleMicrotask(onRemoved);
    return;
  }
  notice.addEventListener(
    'animationend',
    ((web.Event event) {
      // Ignore the end of a tile's animation.
      if (event.target != notice) return;
      notice.remove();
      onRemoved?.call();
    }).toJS,
  );
  // Start on a new frame. Firefox starts an animation at the time of the
  // previous frame. After a long frame that time is old, so the exit can end
  // instantly.
  web.window.requestAnimationFrame(
    ((num _) => notice.classList.add('is-leaving')).toJS,
  );
}
