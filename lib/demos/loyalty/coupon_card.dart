import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'card_reel.dart';
import 'icon_tile.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';
import 'tappable_card.dart';

/// A coupon that looks like a paper coupon. Its terms are on a stub at the
/// bottom, below a dashed tear line with a notch at each end.
class CouponCard extends StatelessWidget {
  const CouponCard(this.coupon, {super.key});

  final Coupon coupon;

  static const _stubHeight = 30.0;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return SizedBox(
      width: 148,
      child: CustomPaint(
        foregroundPainter: _TearLinePainter(
          stubHeight: _stubHeight,
          dashColor: colors.onPrimary,
          notchColor: colors.surface,
        ),
        child: TappableCard(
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
    return ColoredBox(
      color: colors.primary,
      child: Padding(
        padding: const .symmetric(horizontal: 12),
        child: Center(
          child: Text(
            terms,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimary),
          ),
        ),
      ),
    );
  }
}

/// A dashed line along the top edge of a coupon's stub, between two round
/// notches. Paint it outside the card's clip. Inside, the card's smoothed
/// edge shows as a thin outline around each notch.
class _TearLinePainter extends CustomPainter {
  const _TearLinePainter({
    required this.stubHeight,
    required this.dashColor,
    required this.notchColor,
  });

  final double stubHeight;
  final Color dashColor;
  final Color notchColor;

  static const _notchRadius = 7.0;
  static const _dashThickness = 1.5;
  static const _dashLength = 4.0;
  static const _dashGap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - stubHeight;
    final dashPaint = Paint()..color = dashColor;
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
    canvas
      ..drawCircle(Offset(0, y), _notchRadius, notchPaint)
      ..drawCircle(Offset(size.width, y), _notchRadius, notchPaint);
  }

  @override
  bool shouldRepaint(_TearLinePainter oldDelegate) =>
      stubHeight != oldDelegate.stubHeight ||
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
