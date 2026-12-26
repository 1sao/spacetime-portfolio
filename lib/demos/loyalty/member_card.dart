import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';
import 'rolling_points.dart';
import 'tappable_card.dart';

/// The member's name, level, points and barcode.
class MemberCard extends StatelessWidget {
  const MemberCard({super.key, required this.hasBeenSeen});

  final bool hasBeenSeen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = colors.onPrimaryContainer;
    final inkStyle = TextStyle(color: ink);
    return Padding(
      padding: const .symmetric(horizontal: 16),
      child: TappableCard(
        color: colors.primaryContainer,
        child: Theme(
          data: theme.copyWith(
            // Add the color to each style. TextTheme.apply does this in one
            // call, but it also rounds the weights down to whole hundreds, so
            // the text gets bolder in steps during a brand change.
            textTheme: theme.textTheme.merge(
              TextTheme(
                displaySmall: inkStyle,
                titleMedium: inkStyle,
                titleSmall: inkStyle,
                labelMedium: inkStyle,
              ),
            ),
          ),
          child: Padding(
            padding: const .symmetric(horizontal: 20, vertical: 18),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  children: [
                    const Expanded(child: _MemberName()),
                    _MemberLevel(borderColor: ink.withValues(alpha: 0.6)),
                  ],
                ),
                const SizedBox(height: 14),
                _MemberPoints(hasBeenSeen: hasBeenSeen),
                const SizedBox(height: 16),
                const _Barcode(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberName extends StatelessWidget {
  const _MemberName();

  @override
  Widget build(BuildContext context) => Text(
    LoyaltyContent.memberName,
    maxLines: 1,
    overflow: .ellipsis,
    style: TextTheme.of(context).titleMedium,
  );
}

class _MemberLevel extends StatelessWidget {
  const _MemberLevel({required this.borderColor});

  final Color borderColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: StadiumBorder(side: BorderSide(color: borderColor)),
    ),
    child: Padding(
      padding: const .symmetric(horizontal: 10, vertical: 3),
      child: Text(
        LoyaltyContent.memberLevel,
        style: TextTheme.of(context).labelMedium,
      ),
    ),
  );
}

class _MemberPoints extends StatelessWidget {
  const _MemberPoints({required this.hasBeenSeen});

  final bool hasBeenSeen;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .baseline,
    textBaseline: .alphabetic,
    spacing: 8,
    children: [
      RollingPoints(
        LoyaltyContent.memberPoints,
        hasAnimationStarted: hasBeenSeen,
      ),
      Text(LoyaltyContent.pointsUnit, style: TextTheme.of(context).titleSmall),
    ],
  );
}

class _Barcode extends StatelessWidget {
  const _Barcode();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: .all(.circular(8)),
    ),
    child: Padding(
      padding: .symmetric(horizontal: 14, vertical: 7),
      child: SizedBox(
        height: 26,
        width: double.infinity,
        child: CustomPaint(painter: _BarcodePainter()),
      ),
    ),
  );
}

/// A made-up barcode: bars and gaps from a fixed list of widths.
class _BarcodePainter extends CustomPainter {
  const _BarcodePainter();

  /// The widths of the bars and the gaps between them, in turn, in units of
  /// the narrowest.
  static const _widths = [
    2, 1, 1, 3, 2, 1, 1, 2, 3, 1, 1, 1, 2, 2, 1, 3, 1, 1, 2, 1, 3, 2, 1, 1, //
    1, 2, 2, 1, 1, 3, 1, 2, 1, 1, 2, 3, 1, 1, 2, 1, 1, 2, 3, 1, 2, 1, 1, 2,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / _widths.fold(0, (sum, width) => sum + width);
    final ink = Paint()..color = const Color(0xFF111111);
    var x = 0.0;
    for (final (index, width) in _widths.indexed) {
      if (index.isEven) {
        canvas.drawRect(.fromLTWH(x, 0, width * unit, size.height), ink);
      }
      x += width * unit;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter oldDelegate) => false;
}

@PhoneScreenPreview('MemberCard')
Widget memberCardPreview() =>
    const LoyaltyTheme(child: Material(child: MemberCard(hasBeenSeen: true)));
