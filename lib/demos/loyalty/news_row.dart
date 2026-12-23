import 'package:material_ui/material_ui.dart';

import '../../ui/previews.dart';
import 'loyalty_content.dart';
import 'loyalty_theme.dart';

class NewsRow extends StatelessWidget {
  const NewsRow(this.item, {super.key});

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return ListTile(
      onTap: () {},
      leading: CircleAvatar(
        backgroundColor: colors.secondaryContainer,
        foregroundColor: colors.onSecondaryContainer,
        child: const Icon(Icons.campaign_outlined),
      ),
      title: Text(item.title),
      subtitle: Text(item.lastChange),
    );
  }
}

@PhoneScreenPreview('NewsRow')
Widget newsRowPreview() =>
    LoyaltyTheme(child: Material(child: NewsRow(LoyaltyContent.news.first)));
