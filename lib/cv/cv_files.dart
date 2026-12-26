/// The paths of the CV's files, on the site and in the store that they come
/// from.
const cvHtmlPath = 'cv/cv.html';
const cvPdfPath = 'cv/ihor-pakharenko-cv.pdf';

/// A full address, because the site's links open only full addresses in a new
/// tab.
final cvPdfUri = Uri.base.resolve('/$cvPdfPath');

/// An element of the CV's HTML that the site reads.
enum CvElement {
  name('h1'),
  title('.header-title'),
  summary('.summary-text'),
  competency('.competency-tag'),
  job('.job'),
  jobCompany('.job-company'),
  jobRole('.job-role'),
  jobPeriod('.job-period');

  const CvElement(this.selector);

  final String selector;
}
