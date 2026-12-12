import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';

/// The title of a group in the home screen's list, with a "See all" button.
class ListHeading extends StatelessWidget {
  const ListHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .only(left: 18, top: 22, right: 6, bottom: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: .ellipsis,
            style: TextTheme.of(context).titleMedium,
          ),
        ),
        TextButton(onPressed: () {}, child: const Text(LoyaltyContent.seeAll)),
      ],
    ),
  );
}

@PhoneScreenPreview('ListHeading')
Widget listHeadingPreview() => const LoyaltyTheme(
  child: Material(child: ListHeading(LoyaltyContent.couponsTitle)),
);
