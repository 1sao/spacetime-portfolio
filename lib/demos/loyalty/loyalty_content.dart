import 'package:material_ui/material_ui.dart';

/// The words and icons that the loyalty demo shows.
abstract final class LoyaltyContent {
  static const note = '[Why this is a rendition, in one line.]';
  static const semanticLabel = '[What the demo shows, for screen readers.]';
  static const brandName = '[Brand]';
  static const memberName = '[Member name]';
  static const memberInitials = '[AB]';
  static const memberLevel = '[Level]';
  static const memberPoints = '[0000]';
  static const pointsUnit = 'points';

  static const couponsTitle = '[Coupons]';
  static const offersTitle = '[Offers]';
  static const newsTitle = '[News]';
  static const seeAll = 'See all';

  static const homeTab = 'Home';
  static const offersTab = 'Offers';
  static const cardTab = 'Card';
  static const storesTab = 'Stores';

  static const coupons = [
    Coupon(
      deal: '[Deal 1]',
      product: '[Product 1]',
      terms: '[Terms 1]',
      icon: Icons.solar_power,
    ),
    Coupon(
      deal: '[Deal 2]',
      product: '[Product 2]',
      terms: '[Terms 2]',
      icon: Icons.lunch_dining,
    ),
    Coupon(
      deal: '[Deal 3]',
      product: '[Product 3]',
      terms: '[Terms 3]',
      icon: Icons.local_drink,
    ),
    Coupon(
      deal: '[Deal 4]',
      product: '[Product 4]',
      terms: '[Terms 4]',
      icon: Icons.eco,
    ),
    Coupon(
      deal: '[Deal 5]',
      product: '[Product 5]',
      terms: '[Terms 5]',
      icon: Icons.restaurant,
    ),
    Coupon(
      deal: '[Deal 6]',
      product: '[Product 6]',
      terms: '[Terms 6]',
      icon: Icons.water_drop,
    ),
  ];

  static const offers = [
    Offer(title: '[Offer 1]', details: '[Details 1]', icon: Icons.spa),
    Offer(title: '[Offer 2]', details: '[Details 2]', icon: Icons.grass),
    Offer(title: '[Offer 3]', details: '[Details 3]', icon: Icons.soup_kitchen),
    Offer(title: '[Offer 4]', details: '[Details 4]', icon: Icons.inventory_2),
  ];

  static const news = [
    NewsItem(title: '[News 1]', date: '[Date 1]'),
    NewsItem(title: '[News 2]', date: '[Date 2]'),
    NewsItem(title: '[News 3]', date: '[Date 3]'),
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
  const NewsItem({required this.title, required this.date});

  final String title;
  final String date;
}
