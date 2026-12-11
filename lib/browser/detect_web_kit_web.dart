import 'dart:ui_web' as ui_web;

bool detectWebKit() =>
    ui_web.BrowserDetection.instance.browserEngine ==
    ui_web.BrowserEngine.webkit;
