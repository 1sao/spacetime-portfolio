// Publishes the CV: uploads its HTML and its PDF to the Vercel Blob store
// that the site reads them from. The site shows them within about an hour,
// without a new deployment.
//
// Usage: dart run tool/publish_cv.dart <cv.html> <cv.pdf>
//
// The Vercel CLI finds the store through the project that `vercel link`
// linked this folder to.
//
// For local runs, copy both files to `web/cv/`, which Git ignores, under the
// names in `lib/cv/cv_files.dart`.

import 'dart:io';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;
import 'package:spacetime_portfolio/cv/cv_files.dart';

import 'src/upload_to_blob_store.dart';

Future<void> main(List<String> arguments) async {
  final [htmlFile, pdfFile] = arguments;
  checkCvHtml(await File(htmlFile).readAsString());
  await uploadToBlobStore([
    (file: pdfFile, path: cvPdfPath),
    (file: htmlFile, path: cvHtmlPath),
  ]);
}

/// Throws a [FormatException] if [cvHtml] lacks an element that the site
/// reads.
void checkCvHtml(String cvHtml) {
  final page = html.parse(cvHtml).body!;
  final missing = {
    ...page.missing(CvElement.values),
    for (final job in page.querySelectorAll(CvElement.job.selector))
      ...job.missing(const [.jobCompany, .jobRole, .jobPeriod]),
  };
  if (missing.isNotEmpty) {
    throw FormatException('The CV, or a job in it, has no $missing');
  }
}

extension on Element {
  Iterable<String> missing(List<CvElement> elements) => elements
      .map((element) => element.selector)
      .where((selector) => querySelector(selector) == null);
}
