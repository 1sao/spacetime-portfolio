import 'package:material_ui/material_ui.dart';

import '../previews.dart';
import '../spacing.dart';
import '../type.dart';
import 'body_text.dart';
import 'heading.dart';
import 'question_heading.dart';

/// Questions, each above its own answer. For an entry whose demo can be beside
/// the text: the demo leaves no space for a column of questions.
class QuestionList extends StatelessWidget {
  const QuestionList({super.key, required this.questions});

  final List<Question> questions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    spacing: SiteSpacing.paragraph,
    children: [
      Heading('Q&A', level: 4, style: context.type.listLabel),
      ...questions,
    ],
  );
}

/// An item of a [QuestionList]: a question above its answer.
class Question extends StatelessWidget {
  const Question(this.text, {super.key, required this.answer});

  final String text;
  final BodyText answer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [QuestionHeading(text, level: 5), answer],
  );
}

@ReadingPreview('QuestionList')
Widget questionListPreview() => const QuestionList(
  questions: [
    Question('[A question?]', answer: BodyText('[Its answer.]')),
    Question('[Another question?]', answer: BodyText('[Its answer.]')),
  ],
);
