import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';

/// The brand's name, search and the member's avatar, below the status bar.
class LoyaltyAppBar extends StatelessWidget {
  const LoyaltyAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: .only(
        top: MediaQuery.paddingOf(context).top,
        left: 18,
        right: 12,
      ),
      child: SizedBox(
        height: 58,
        child: Row(
          spacing: 4,
          children: [
            Expanded(
              child: Text(
                LoyaltyContent.brandName,
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: .w700,
                ),
              ),
            ),
            IconButton(
              onPressed: () {},
              icon: Icon(Icons.search, color: colors.primary),
            ),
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
        ),
      ),
    );
  }
}

@PhoneScreenPreview('LoyaltyAppBar')
Widget loyaltyAppBarPreview() =>
    const LoyaltyTheme(child: Material(child: LoyaltyAppBar()));
