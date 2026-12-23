import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'loyalty_brand.dart';

final shownBrandProvider = NotifierProvider<ShownBrandNotifier, LoyaltyBrand>(
  ShownBrandNotifier.new,
);

class ShownBrandNotifier extends Notifier<LoyaltyBrand> {
  @override
  LoyaltyBrand build() => .marineris;

  set brand(LoyaltyBrand brand) => state = brand;
}
