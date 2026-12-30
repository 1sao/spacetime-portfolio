import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../demos/device_kind.dart';
import '../../viewport/window_size.dart';
import '../colors.dart';
import '../previews.dart';
import '../spacing.dart';
import '../type.dart';
import 'app_demo/device_fit.dart';
import 'app_demo/device_frame.dart';
import 'body_text.dart';
import 'heading.dart';

/// A question beside its [answer]. In a window that is not
/// [WidthClass.large], the question is above the answer, or left out if
/// [isOnlyBesideAnswer].
class QuestionRow extends ConsumerWidget {
  const QuestionRow(
    this.question, {
    super.key,
    this.isOnlyBesideAnswer = false,
    required this.answer,
  });

  final String question;
  final bool isOnlyBesideAnswer;
  final BodyText answer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final widthClass = ref.watch(
      windowSizeProvider.select((window) => window.widthClass),
    );
    final heading = Heading(
      question,
      level: 4,
      style: context.type.body.copyWith(
        color: SiteColors.lampWhite,
        fontWeight: .w600,
      ),
    );
    return switch (widthClass) {
      .large => Row(
        crossAxisAlignment: .start,
        spacing: SiteSpacing.columnGap,
        children: [
          SizedBox(width: _questionWidth, child: heading),
          Expanded(child: answer),
        ],
      ),
      .compact || .medium || .expanded => Column(
        crossAxisAlignment: .start,
        children: [if (!isOnlyBesideAnswer) heading, answer],
      ),
    };
  }

  // Make the question as wide as a phone demo.
  static double get _questionWidth {
    const phone = DeviceKind.phone;
    final frameSize = DeviceFrame.sizeOf(
      phone,
      .of(.rightOfText),
      phone.screenSize,
    );
    final scale = phone.fittedScale(
      widthClass: .large,
      frameWidth: frameSize.width,
      maxWidth: .infinity,
    );
    return scale * frameSize.width;
  }
}

@ReadingPreview('QuestionRow')
Widget questionRowPreview() => const QuestionRow(
  '[A question?]',
  answer: BodyText('[Its answer, in two or three sentences.]'),
);
