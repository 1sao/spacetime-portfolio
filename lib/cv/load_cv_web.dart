import 'dart:convert';
import 'dart:js_interop';

import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

import 'cv.dart';
import 'cv_files.dart';

Future<Cv> loadCv() async {
  // Decode the text here, because http.read takes a file for Latin-1 if the
  // server names no charset.
  final html = utf8.decode(await http.readBytes(Uri(path: '/$cvHtmlPath')));
  final page = web.DOMParser().parseFromString(html.toJS, 'text/html').body!;
  return Cv(
    name: page.textOf(.name),
    title: page.textOf(.title),
    summary: page.textOf(.summary),
    competencies: [
      for (final competency in page.allOf(.competency)) competency.text,
    ],
    jobs: [
      for (final job in page.allOf(.job))
        Job(
          company: job.textOf(.jobCompany),
          role: job.textOf(.jobRole),
          period: job.textOf(.jobPeriod),
        ),
    ],
  );
}

extension on web.Element {
  String get text => textContent!.replaceAll(RegExp(r'\s+'), ' ').trim();

  String textOf(CvElement element) => allOf(element).first.text;

  List<web.Element> allOf(CvElement element) {
    final matches = querySelectorAll(element.selector);
    if (matches.length == 0) {
      throw FormatException('No ${element.selector} in the CV');
    }
    return [
      for (var i = 0; i < matches.length; i++) matches.item(i)! as web.Element,
    ];
  }
}
