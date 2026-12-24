import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';

/// Shows zeros until [hasAnimationStarted] is true, then rolls each digit to
/// its place in [points]. The last digit stops last. With reduced motion, shows
/// [points] from the start.
class RollingPoints extends HookWidget {
  const RollingPoints(
    this.points, {
    super.key,
    required this.hasAnimationStarted,
  });

  final int points;
  final bool hasAnimationStarted;

  @override
  Widget build(BuildContext context) {
    // Keep the points when the app's list scrolls them away. Without this, they
    // roll again when they come back.
    useAutomaticKeepAlive();
    final style = TextTheme.of(context).displaySmall?.copyWith(
      // Give all digits one width. Without this, the number changes its width
      // while it rolls.
      fontFeatures: const [.tabularFigures()],
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text('$points', style: style);
    }
    return DefaultTextStyle.merge(
      style: style,
      child: Row(
        mainAxisSize: .min,
        crossAxisAlignment: .baseline,
        textBaseline: .alphabetic,
        children: [
          for (final (index, digit) in '$points'.split('').indexed)
            _DigitReel(
              turns: index + 1,
              digit: int.parse(digit),
              hasAnimationStarted: hasAnimationStarted,
            ),
        ],
      ),
    );
  }
}

/// A strip of the digits 0 to 9, over and over, of which one digit shows. Once
/// [hasAnimationStarted] is true, it goes around [turns] times and stops at
/// [digit].
class _DigitReel extends StatelessWidget {
  const _DigitReel({
    required this.turns,
    required this.digit,
    required this.hasAnimationStarted,
  });

  final int turns;
  final int digit;
  final bool hasAnimationStarted;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: TweenAnimationBuilder(
      tween: Tween<double>(
        begin: 0,
        end: hasAnimationStarted ? 10.0 * turns + digit : 0,
      ),
      duration: Duration(milliseconds: 1000 + 300 * turns),
      curve: Curves.easeInOutCubic,
      builder: (_, position, _) => Stack(
        children: [
          for (final index in [position.floor(), position.floor() + 1])
            FractionalTranslation(
              translation: Offset(0, index - position),
              child: Text('${index % 10}'),
            ),
        ],
      ),
    ),
  );
}

@PhoneScreenPreview('RollingPoints')
Widget rollingPointsPreview() => const LoyaltyTheme(
  child: Material(
    child: RollingPoints(
      LoyaltyContent.memberPoints,
      hasAnimationStarted: true,
    ),
  ),
);
