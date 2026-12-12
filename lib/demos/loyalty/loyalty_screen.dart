import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import '../android/android_system_bars.dart';
import 'loyalty_app_bar.dart';
import 'loyalty_theme.dart';
import 'member_card.dart';

/// The home screen of a white-label loyalty app.
class LoyaltyScreen extends StatelessWidget {
  const LoyaltyScreen({super.key});

  @override
  Widget build(BuildContext context) => const LoyaltyTheme(
    child: AndroidSystemBars(
      child: Material(
        child: Column(
          children: [
            LoyaltyAppBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: .only(top: 8),
                child: MemberCard(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

@PhoneScreenPreview('LoyaltyScreen')
Widget loyaltyScreenPreview() => const LoyaltyScreen();
