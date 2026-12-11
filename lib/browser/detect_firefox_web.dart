import 'dart:ui_web' as ui_web;

bool detectFirefox() =>
    ui_web.BrowserDetection.instance.browserEngine ==
    ui_web.BrowserEngine.firefox;
