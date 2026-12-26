import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html;
import 'package:spacetime_portfolio/cv/cv_files.dart';

import '../../tool/publish_cv.dart';

void main() {
  const cv = '''
<h1>Name</h1>
<div class="header-title">Title</div>
<div class="summary-text">Summary</div>
<span class="competency-tag">Competency</span>
<div class="job">
  <span class="job-company">Company</span>
  <span class="job-period">2020 - 2024</span>
  <div class="job-role">Role</div>
</div>''';

  test('accepts a CV with every element that the site reads', () {
    expect(() => checkCvHtml(cv), returnsNormally);
  });

  for (final CvElement(:selector) in CvElement.values) {
    test('refuses a CV without $selector', () {
      final page = html.parse(cv);
      page.querySelector(selector)!.remove();
      expect(() => checkCvHtml(page.outerHtml), throwsFormatException);
    });
  }

  test('refuses a CV in which only some jobs have a role', () {
    const jobWithoutRole = '''
<div class="job">
  <span class="job-company">Company</span>
  <span class="job-period">2020 - 2024</span>
</div>''';
    expect(() => checkCvHtml('$cv$jobWithoutRole'), throwsFormatException);
  });
}
