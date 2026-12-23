import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'brand_logo.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';

/// The brand's logo and the member's avatar.
class LoyaltyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LoyaltyAppBar({super.key});

  static const _height = 58.0;

  @override
  Size get preferredSize => const .fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return AppBar(
      toolbarHeight: _height,
      titleSpacing: 18,
      title: const BrandLogo(),
      actionsPadding: const .only(right: 12),
      actions: [
        InkResponse(
          onTap: () {},
          radius: 22,
          child: CircleAvatar(
            radius: 17,
            backgroundColor: colors.secondaryContainer,
            foregroundColor: colors.onSecondaryContainer,
            child: const Text(
              LoyaltyContent.memberInitials,
              style: TextStyle(fontSize: 11, fontWeight: .w600),
            ),
          ),
        ),
      ],
    );
  }
}

@PhoneScreenPreview('LoyaltyAppBar')
Widget loyaltyAppBarPreview() =>
    const LoyaltyTheme(child: Scaffold(appBar: LoyaltyAppBar()));
