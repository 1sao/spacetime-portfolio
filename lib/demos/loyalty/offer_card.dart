import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'card_reel.dart';
import 'icon_tile.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';
import 'tappable_card.dart';

class OfferCard extends StatelessWidget {
  const OfferCard(this.offer, {super.key});

  final Offer offer;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 264,
    child: TappableCard(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Expanded(
            child: IconTile(icon: offer.icon, tone: .tertiary),
          ),
          _OfferText(offer),
        ],
      ),
    ),
  );
}

class _OfferText extends StatelessWidget {
  const _OfferText(this.offer);

  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const .symmetric(horizontal: 14, vertical: 13),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 4,
        children: [
          Text(
            offer.title,
            maxLines: 2,
            overflow: .ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          Text(
            offer.details,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

@PhoneScreenPreview('OfferCard')
Widget offerCardPreview() => LoyaltyTheme(
  child: Material(
    child: CardReel(
      title: LoyaltyContent.offersTitle,
      cards: [for (final offer in LoyaltyContent.offers) OfferCard(offer)],
    ),
  ),
);
