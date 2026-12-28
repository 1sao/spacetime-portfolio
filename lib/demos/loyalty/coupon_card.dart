import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'card_reel.dart';
import 'icon_tile.dart';
import 'loyalty_content.dart';
import 'loyalty_look.dart';
import 'loyalty_theme.dart';
import 'tappable_card.dart';

/// A coupon that can look like a paper one, with its terms on a stub below a
/// tear line.
class CouponCard extends StatelessWidget {
  const CouponCard(this.coupon, {super.key});

  final Coupon coupon;

  static const _stubHeight = 30.0;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final cardColor = CardTheme.of(context).color!;
    final paperness = LoyaltyLook.of(context).couponPaperness;
    return SizedBox(
      width: 148,
      child: CustomPaint(
        foregroundPainter: _TearLinePainter(
          stubHeight: _stubHeight,
          paperness: paperness,
          dashColor: colors.onPrimary,
          notchColor: colors.surface,
        ),
        child: TappableCard(
          child: CustomPaint(
            painter: _StubPainter(
              stubHeight: _stubHeight,
              cornerRadius: TappableCard.cornerRadiusOf(context),
              color: .lerp(cardColor, colors.primary, paperness)!,
              cardColor: cardColor,
            ),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Expanded(
                  child: IconTile(icon: coupon.icon, tone: .secondary),
                ),
                _CouponDeal(coupon),
                SizedBox(height: _stubHeight, child: _CouponStub(coupon.terms)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CouponDeal extends StatelessWidget {
  const _CouponDeal(this.coupon);

  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const .symmetric(horizontal: 12, vertical: 7),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            coupon.deal,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          Text(
            coupon.product,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _CouponStub extends StatelessWidget {
  const _CouponStub(this.terms);

  final String terms;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final paperness = LoyaltyLook.of(context).couponPaperness;
    return Padding(
      padding: const .symmetric(horizontal: 12),
      child: Center(
        child: Text(
          terms,
          maxLines: 1,
          overflow: .ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: .lerp(colors.onSurfaceVariant, colors.onPrimary, paperness),
          ),
        ),
      ),
    );
  }
}

/// Fills the stub at the bottom of a coupon, with lower corners as round as the
/// card's. Paint it under the card's content, because it also paints over the
/// area above the stub.
class _StubPainter extends CustomPainter {
  const _StubPainter({
    required this.stubHeight,
    required this.cornerRadius,
    required this.color,
    required this.cardColor,
  });

  final double stubHeight;
  final double cornerRadius;
  final Color color;
  final Color cardColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: right, height: bottom) = size;
    final stubTop = bottom - stubHeight;
    // Draw a box with four equal corners that starts above the stub, then cover
    // the part above the stub. A box with only two round corners needs its own
    // GPU program, and the page stutters while that program compiles.
    canvas
      ..drawRRect(
        .fromLTRBR(
          0,
          stubTop - cornerRadius,
          right,
          bottom,
          .circular(cornerRadius),
        ),
        Paint()..color = color,
      )
      // Start the cover above the box's top edge. Without this, that smoothed
      // edge shows as a thin line.
      ..drawRect(
        .fromLTRB(0, stubTop - 2 * cornerRadius, right, stubTop),
        Paint()..color = cardColor,
      );
  }

  @override
  bool shouldRepaint(_StubPainter oldDelegate) =>
      stubHeight != oldDelegate.stubHeight ||
      cornerRadius != oldDelegate.cornerRadius ||
      color != oldDelegate.color ||
      cardColor != oldDelegate.cardColor;
}

/// A dashed line along the top edge of a coupon's stub, between two round
/// notches. Paint it over the whole card. The notches are circles in the color
/// behind the card, so a ripple over them would show that they are not holes.
class _TearLinePainter extends CustomPainter {
  const _TearLinePainter({
    required this.stubHeight,
    required this.paperness,
    required this.dashColor,
    required this.notchColor,
  });

  final double stubHeight;
  final double paperness;
  final Color dashColor;
  final Color notchColor;

  static const _notchRadius = 7.0;
  static const _dashThickness = 1.5;
  static const _dashLength = 4.0;
  static const _dashGap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - stubHeight;
    final dashPaint = Paint()..color = dashColor.withValues(alpha: paperness);
    const start = _notchRadius + 4;
    final end = size.width - start;
    for (var x = start; x + _dashLength <= end; x += _dashLength + _dashGap) {
      canvas.drawRect(.fromLTWH(x, y, _dashLength, _dashThickness), dashPaint);
    }

    // Paint the notches in the color behind the card, instead of cutting them
    // out with a clip. A smooth clip in this shape freezes the page for about
    // 0.25 s the first time, while its GPU programs compile. A hard-edged clip
    // looks jagged.
    final notchPaint = Paint()..color = notchColor;
    final notchRadius = _notchRadius * paperness;
    canvas
      ..drawCircle(Offset(0, y), notchRadius, notchPaint)
      ..drawCircle(Offset(size.width, y), notchRadius, notchPaint);
  }

  @override
  bool shouldRepaint(_TearLinePainter oldDelegate) =>
      stubHeight != oldDelegate.stubHeight ||
      paperness != oldDelegate.paperness ||
      dashColor != oldDelegate.dashColor ||
      notchColor != oldDelegate.notchColor;
}

@PhoneScreenPreview('CouponCard')
Widget couponCardPreview() => LoyaltyTheme(
  child: Material(
    child: CardReel(
      title: LoyaltyContent.couponsTitle,
      cards: [for (final coupon in LoyaltyContent.coupons) CouponCard(coupon)],
    ),
  ),
);
