import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Fades out the host page's loading notice, then removes it.
void removeLoadingNotice() {
  final notice = web.document.getElementById('loading-notice');
  if (notice == null) return;
  notice.addEventListener(
    'transitionend',
    ((web.Event _) => notice.remove()).toJS,
  );
  // Start hiding on a new frame. Firefox starts a transition at the time of the
  // previous frame. After a long frame that time is old, so the fade can end
  // instantly.
  web.window.requestAnimationFrame(
    ((num _) => notice.classList.add('is-hidden')).toJS,
  );
}

/// Removes the host page's loading notice with no fade, for a scene that
/// shows the notice's color in its first frame.
void removeLoadingNoticeAtOnce() =>
    web.document.getElementById('loading-notice')?.remove();
