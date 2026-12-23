import 'package:material_ui/material_ui.dart';

/// The words and icons that the loyalty demo shows.
abstract final class LoyaltyContent {
  static const note = "Artist's rendition";
  static const semanticLabel = 'A phone with a loyalty app';
  static const brandScaleLabel = 'Brand';

  static const memberName = 'Max Collins';
  static const memberInitials = 'MC';
  static const memberLevel = 'Member';
  static const memberPoints = 1337;
  static const pointsUnit = 'points';

  static const couponsTitle = 'Coupons';
  static const offersTitle = 'Offers';
  static const newsTitle = 'News';
  static const seeAll = 'See all';

  static const homeTab = 'Home';
  static const offersTab = 'Offers';
  static const scanAndPayTab = 'Scan & Pay';
  static const storesTab = 'Stores';

  static const coupons = [
    Coupon(
      deal: '20% off',
      product: 'Solar film',
      terms: 'Ends tomorrow',
      icon: Icons.solar_power,
    ),
    Coupon(
      deal: 'Free',
      product: 'Juice pouches',
      terms: 'For 400 points',
      icon: Icons.local_drink,
    ),
    Coupon(
      deal: '15% off',
      product: 'Red romaine',
      terms: 'Ends in 3 days',
      icon: Icons.eco,
    ),
    Coupon(
      deal: '30% off',
      product: 'Meal trays',
      terms: 'Members only',
      icon: Icons.restaurant,
    ),
    Coupon(
      deal: '10% off',
      product: 'Water filters',
      terms: 'Ends today',
      icon: Icons.water_drop,
    ),
  ];

  static const offers = [
    Offer(
      title: 'Double points on fresh greens',
      details: 'Grown on board, picked this week',
      icon: Icons.spa,
    ),
    Offer(
      title: 'Grow kits for your cabin',
      details: 'Suitable for low orbit conditions',
      icon: Icons.grass,
    ),
  ];

  static const news = [
    NewsItem(
      title: 'New holiday schedule for stores in the Tharsis region',
      lastChange: 'Posted: just now',
    ),
    NewsItem(
      title: 'Pay with points at the fuel dock',
      lastChange: 'Updated: yesterday',
    ),
    NewsItem(
      title: 'Recycle used filtration systems and earn bonus points',
      lastChange: 'Posted: a week ago',
    ),
  ];
}

/// A deal on one product.
class Coupon {
  const Coupon({
    required this.deal,
    required this.product,
    required this.terms,
    required this.icon,
  });

  final String deal;
  final String product;
  final String terms;
  final IconData icon;
}

/// A promotion that is not limited to one product, unlike a [Coupon].
class Offer {
  const Offer({required this.title, required this.details, required this.icon});

  final String title;
  final String details;
  final IconData icon;
}

class NewsItem {
  const NewsItem({required this.title, required this.lastChange});

  final String title;
  final String lastChange;
}
