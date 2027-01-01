import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../logo_pile.dart';
import '../tech_logos.dart';
import 'logo_opinions.dart';

/// Decides when the owner talks about the logo in the visitor's hand.
class LogoSpeech extends ChangeNotifier {
  LogoSpeech(this._pile) {
    _pile.addListener(_update);
  }

  static const _timeAfterDrag = Duration(seconds: 1);

  final LogoPile _pile;

  /// Where the speech box can open, in the coordinates of the pile.
  Rect speechBoxSpace = .zero;

  TechLogo? _heldLogo;
  TechLogo? _topic;
  var _isFinished = false;
  Timer? _closing;

  /// The logo that the owner talks about. Null while the speech box is closed.
  TechLogo? get topic => _topic;

  bool get isExcited => (_heldLogo ?? _topic)?.isFavorite ?? false;

  /// Call this when the speech box shows the whole opinion on the [topic].
  void finish(TechLogo? topic) {
    if (topic != _topic) return;
    _isFinished = true;
    _update();
  }

  void _update() {
    final heldLogo = _pile.heldLogo;
    if (heldLogo != null) {
      _closing?.cancel();
      _closing = null;
    } else if (_topic != null && _isFinished) {
      _closing ??= Timer(_timeAfterDrag, () => _show(null, heldLogo: null));
    }
    _show(_nextTopic(heldLogo), heldLogo: heldLogo);
  }

  TechLogo? _nextTopic(TechLogo? heldLogo) {
    if (heldLogo == null || heldLogo == _topic) return _topic;
    // Keep the speech box closed while the held logo is where the speech box
    // opens. Without this, the speech box covers a logo that the visitor pulls
    // out from beside the photo.
    return _pile.isLogoIn(speechBoxSpace, heldLogo) ? null : heldLogo;
  }

  void _show(TechLogo? topic, {required TechLogo? heldLogo}) {
    if (topic == _topic && heldLogo == _heldLogo) return;
    if (topic != _topic) _isFinished = false;
    _topic = topic;
    _heldLogo = heldLogo;
    notifyListeners();
  }

  @override
  void dispose() {
    _pile.removeListener(_update);
    _closing?.cancel();
    super.dispose();
  }
}
