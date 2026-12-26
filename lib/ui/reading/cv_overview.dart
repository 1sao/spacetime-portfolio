import 'package:material_ui/material_ui.dart';

import '../../cv/cv.dart';
import '../colors.dart';
import '../previews.dart';
import '../spacing.dart';
import '../type.dart';
import 'heading.dart';

class CvOverview extends StatelessWidget {
  const CvOverview(this.cv, {super.key});

  final Cv cv;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return ColoredBox(
      color: SiteColors.panelRim,
      isAntiAlias: false,
      child: Padding(
        padding: const .all(24),
        child: DefaultTextStyle(
          style: type.body.copyWith(fontSize: 16, height: 1.55),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              // Without this, a large font breaks the name inside a word
              // on a phone.
              FittedBox(
                fit: .scaleDown,
                alignment: .centerLeft,
                child: Heading(
                  cv.name,
                  level: 3,
                  style: type.sectionHeading.copyWith(fontSize: 34),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                cv.title.toUpperCase(),
                style: type.cvSectionHeading.copyWith(
                  color: SiteColors.dialGray,
                ),
              ),
              _CvSection('Professional summary', child: Text(cv.summary)),
              _CvSection(
                'Core competencies',
                child: Wrap(
                  spacing: SiteSpacing.xs,
                  runSpacing: SiteSpacing.xs,
                  children: [
                    for (final competency in cv.competencies)
                      _Competency(competency),
                  ],
                ),
              ),
              _CvSection(
                'Work experience',
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: SiteSpacing.paragraph,
                  children: [for (final job in cv.jobs) _JobSummary(job)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CvSection extends StatelessWidget {
  const _CvSection(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      const SizedBox(height: 26),
      Heading(
        title.toUpperCase(),
        level: 4,
        style: context.type.cvSectionHeading,
      ),
      const SizedBox(height: SiteSpacing.xs),
      const ColoredBox(
        color: SiteColors.dividerLine,
        isAntiAlias: false,
        child: SizedBox(height: SiteSpacing.pixel),
      ),
      const SizedBox(height: 14),
      child,
    ],
  );
}

class _Competency extends StatelessWidget {
  const _Competency(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: SiteColors.competencyTag,
    isAntiAlias: false,
    child: Padding(
      padding: const .symmetric(horizontal: 10, vertical: 3),
      child: Text(name, style: const TextStyle(fontSize: 14.5)),
    ),
  );
}

class _JobSummary extends StatelessWidget {
  const _JobSummary(this.job);

  final Job job;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      Wrap(
        alignment: .spaceBetween,
        crossAxisAlignment: .center,
        spacing: SiteSpacing.sm,
        children: [
          Heading(
            job.company,
            level: 5,
            style: context.type.entryHeading.copyWith(fontSize: 19),
          ),
          Text(job.period, style: context.type.entryDetails),
        ],
      ),
      Text(job.role, style: const TextStyle(fontWeight: .w600)),
    ],
  );
}

@ReadingPreview('CvOverview')
Widget cvOverviewPreview() => const CvOverview(
  Cv(
    name: '[Name]',
    title: '[Title]',
    summary: '[Three or four sentences: what I do, and for how long.]',
    competencies: ['[Competency]', '[Another competency]'],
    jobs: [
      Job(company: '[Company]', role: '[Role]', period: '[Start] - [End]'),
      Job(company: '[Company]', role: '[Role]', period: '[Start] - [End]'),
    ],
  ),
);
