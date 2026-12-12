import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../android/android_system_bars.dart';
import 'card_reel.dart';
import 'coupon_card.dart';
import 'list_heading.dart';
import 'loyalty_app_bar.dart';
import 'loyalty_content.dart';
import 'loyalty_navigation_bar.dart';
import 'loyalty_theme.dart';
import 'member_card.dart';
import 'news_row.dart';
import 'offer_card.dart';

/// The home screen of a white-label loyalty app.
class LoyaltyScreen extends StatelessWidget {
  const LoyaltyScreen({super.key});

  @override
  Widget build(BuildContext context) => const LoyaltyTheme(
    child: AndroidSystemBars(
      child: Scaffold(
        extendBody: true,
        appBar: LoyaltyAppBar(),
        bottomNavigationBar: LoyaltyNavigationBar(),
        body: _HomeList(),
      ),
    ),
  );
}

class _HomeList extends StatelessWidget {
  const _HomeList();

  @override
  Widget build(BuildContext context) => ListView(
    padding: .only(
      top: 8,
      // End the list above the navigation bar. The list goes on behind the
      // bar, and the Scaffold gives the bar's height as padding.
      bottom: MediaQuery.paddingOf(context).bottom + 12,
    ),
    children: [
      const MemberCard(),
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

@PhoneScreenPreview('LoyaltyScreen')
Widget loyaltyScreenPreview() => const LoyaltyScreen();
