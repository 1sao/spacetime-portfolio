import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../android/android_navigation_tab.dart';
import 'blending_material.dart';
import 'loyalty_content.dart';
import 'loyalty_look.dart';
import 'loyalty_theme.dart';

class LoyaltyNavigationBar extends StatelessWidget {
  const LoyaltyNavigationBar({super.key});

  static const _height = 72.0;

  @override
  Widget build(BuildContext context) {
    final floatAmount = LoyaltyLook.of(context).navigationBarFloat;
    final gestureBarHeight = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding:
          EdgeInsets.fromLTRB(14, 0, 14, gestureBarHeight + 6) * floatAmount,
      child: BlendingMaterial(
        color: ColorScheme.of(context).surfaceContainer,
        borderRadius: .circular(_height / 2 * floatAmount),
        elevation: 6 * floatAmount,
        child: Padding(
          padding: .only(bottom: gestureBarHeight * (1 - floatAmount)),
          // Hide the gesture bar from NavigationBar. Without this, it adds the
          // gesture bar's height again, under its tabs.
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              height: _height,
              destinations: const [
                AndroidNavigationTab(
                  label: LoyaltyContent.homeTab,
                  icon: Icons.home,
                  isSelected: true,
                ),
                AndroidNavigationTab(
                  label: LoyaltyContent.offersTab,
                  icon: Icons.local_offer_outlined,
                ),
                AndroidNavigationTab(
                  label: LoyaltyContent.scanAndPayTab,
                  icon: Icons.qr_code_scanner,
                ),
                AndroidNavigationTab(
                  label: LoyaltyContent.storesTab,
                  icon: Icons.storefront_outlined,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@PhoneScreenPreview('LoyaltyNavigationBar')
Widget loyaltyNavigationBarPreview() =>
    const LoyaltyTheme(child: LoyaltyNavigationBar());
