import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../browser/copy_site.dart'
    if (dart.library.js_interop) '../../browser/copy_site_web.dart';

typedef SiteCopier = Future<ui.Image> Function({required int maxSide});

final siteCopierProvider = Provider<SiteCopier>((ref) => copySite);
