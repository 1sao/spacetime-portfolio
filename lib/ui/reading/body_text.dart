import 'package:material_ui/material_ui.dart';

import '../previews.dart';
import '../spacing.dart';
import '../type.dart';

class BodyText extends StatelessWidget {
  const BodyText(String this.text, {super.key}) : spans = null;

  const BodyText.rich(List<InlineSpan> this.spans, {super.key}) : text = null;

  final String? text;
  final List<InlineSpan>? spans;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: SiteSpacing.bodyTextMaxWidth),
    child: Text.rich(
      TextSpan(text: text, children: spans),
      style: context.type.body,
    ),
  );
}

@ReadingPreview('BodyText')
Widget bodyTextPreview() => const BodyText(
  '[Two or three sentences about my work: the platforms, the kind of '
  'teams, what I care about in an app.]',
);
