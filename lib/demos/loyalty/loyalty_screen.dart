import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../android/android_system_bars.dart';
import 'card_reel.dart';
import 'coupon_card.dart';
import 'list_heading.dart';
import 'loyalty_app_bar.dart';
import 'loyalty_brand.dart';
import 'loyalty_content.dart';
import 'loyalty_navigation_bar.dart';
import 'loyalty_theme.dart';
import 'member_card.dart';
import 'news_row.dart';
import 'offer_card.dart';
import 'shown_brand.dart';

/// The home screen of a white-label loyalty app.
class LoyaltyScreen extends StatelessWidget {
  const LoyaltyScreen({super.key, required this.hasBeenSeen});

  final bool hasBeenSeen;

  @override
  Widget build(BuildContext context) => LoyaltyTheme(
    child: AndroidSystemBars(
      child: Scaffold(
        extendBody: true,
        appBar: const LoyaltyAppBar(),
        bottomNavigationBar: const LoyaltyNavigationBar(),
        body: _HomeList(hasBeenSeen: hasBeenSeen),
      ),
    ),
  );
}

class _HomeList extends StatelessWidget {
  const _HomeList({required this.hasBeenSeen});

  final bool hasBeenSeen;

  @override
  Widget build(BuildContext context) => ListView(
    padding: .only(
      top: 8,
      // End the list above the navigation bar. The list goes on behind the
      // bar, and the Scaffold gives the bar's height as padding.
      bottom: MediaQuery.paddingOf(context).bottom + 12,
    ),
    children: [
      MemberCard(hasBeenSeen: hasBeenSeen),
      CardReel(
        title: LoyaltyContent.couponsTitle,
        cards: [
          for (final coupon in LoyaltyContent.coupons) CouponCard(coupon),
        ],
      ),
      CardReel(
        title: LoyaltyContent.offersTitle,
        cards: [for (final offer in LoyaltyContent.offers) OfferCard(offer)],
      ),
      const ListHeading(LoyaltyContent.newsTitle),
      for (final item in LoyaltyContent.news) NewsRow(item),
    ],
  );
}

@PhoneScreenPreview('LoyaltyScreen', name: 'Marineris')
Widget marinerisPreview() => _screenPreview(.marineris);

@PhoneScreenPreview('LoyaltyScreen', name: 'Sagittarius')
Widget sagittariusPreview() => _screenPreview(.sagittarius);

@PhoneScreenPreview('LoyaltyScreen', name: 'Orion')
Widget orionPreview() => _screenPreview(.orion);

Widget _screenPreview(LoyaltyBrand brand) => ProviderScope(
  overrides: [shownBrandProvider.overrideWithBuild((_, _) => brand)],
  child: const LoyaltyScreen(hasBeenSeen: true),
);
