import 'package:flutter_hooks/flutter_hooks.dart';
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
import 'scrolled_under_shade.dart';

/// The home screen of a white-label loyalty app.
class LoyaltyScreen extends StatelessWidget {
  const LoyaltyScreen({super.key});

  @override
  Widget build(BuildContext context) => const LoyaltyTheme(
    child: AndroidSystemBars(
      child: Scaffold(
        extendBody: true,
        bottomNavigationBar: LoyaltyNavigationBar(),
        body: Column(
          children: [
            LoyaltyAppBar(),
            Expanded(child: _HomeList()),
          ],
        ),
      ),
    ),
  );
}

class _HomeList extends HookWidget {
  const _HomeList();

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();
    return Stack(
      children: [
        ListView(
          controller: scrollController,
          padding: .only(
            top: 8,
            // Let the last row scroll clear of the navigation bar. With
            // extendBody, the scaffold gives the bar's height as padding.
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
              cards: [
                for (final offer in LoyaltyContent.offers) OfferCard(offer),
              ],
            ),
            const ListHeading(LoyaltyContent.newsTitle),
            for (final item in LoyaltyContent.news) NewsRow(item),
          ],
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ScrolledUnderShade(scrollController: scrollController),
        ),
      ],
    );
  }
}

@PhoneScreenPreview('LoyaltyScreen')
Widget loyaltyScreenPreview() => const LoyaltyScreen();
