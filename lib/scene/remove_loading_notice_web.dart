import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Hides the host page's loading notice, then removes it.
void removeLoadingNotice() {
  final notice = web.document.getElementById('loading-notice');
  if (notice == null) return;
  notice.addEventListener(
    'transitionend',
    ((web.Event _) => notice.remove()).toJS,
  );
  // Start hiding on a new frame. Firefox starts a transition at the time of the
  // previous frame. After a long frame that time is old, so the notice can go
  // before its rows have left.
  web.window.requestAnimationFrame(
    ((num _) => notice.classList.add('is-hidden')).toJS,
  );
}
