import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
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
                _Tab(
                  label: LoyaltyContent.homeTab,
                  icon: Icons.home,
                  isSelected: true,
                ),
                _Tab(
                  label: LoyaltyContent.offersTab,
                  icon: Icons.local_offer_outlined,
                ),
                _Tab(
                  label: LoyaltyContent.scanAndPayTab,
                  icon: Icons.qr_code_scanner,
                ),
                _Tab(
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

/// Replaces [NavigationDestination], which draws its ripple and hover color
/// in wrong places when the drawn phone around the app is turned.
class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.icon,
    this.isSelected = false,
  });

  final String label;
  final IconData icon;
  final bool isSelected;

  static const _pillTop = 10.0;
  static const _pillSize = Size(64, 32);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Stack(
      alignment: .topCenter,
      children: [
        Positioned(
          top: _pillTop,
          child: Column(
            spacing: 4,
            children: [
              SizedBox.fromSize(
                size: _pillSize,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: isSelected ? colors.secondaryContainer : null,
                  ),
                  child: Icon(
                    icon,
                    color: isSelected
                        ? colors.onSecondaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isSelected
                      ? colors.onSurface
                      : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: Material(
            type: .transparency,
            child: _PillInkResponse(onTap: () {}),
          ),
        ),
      ],
    );
  }
}

/// Takes taps on a whole [_Tab], and shows them on its pill.
class _PillInkResponse extends InkResponse {
  const _PillInkResponse({required super.onTap})
    : super(
        containedInkWell: true,
        highlightShape: .rectangle,
        customBorder: const StadiumBorder(),
      );

  @override
  RectCallback getRectCallback(RenderBox referenceBox) =>
      () =>
          Offset(
            (referenceBox.size.width - _Tab._pillSize.width) / 2,
            _Tab._pillTop,
          ) &
          _Tab._pillSize;
}

@PhoneScreenPreview('LoyaltyNavigationBar')
Widget loyaltyNavigationBarPreview() =>
    const LoyaltyTheme(child: LoyaltyNavigationBar());
