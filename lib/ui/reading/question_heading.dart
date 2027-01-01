import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../type.dart';
import 'heading.dart';

class QuestionHeading extends StatelessWidget {
  const QuestionHeading(this.question, {super.key, required this.level});

  final String question;
  final int level;

  @override
  Widget build(BuildContext context) => Heading(
    question,
    level: level,
    style: context.type.body.copyWith(
      color: SiteColors.lampWhite,
      fontWeight: .w600,
    ),
  );
}
