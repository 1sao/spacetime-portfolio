import 'package:material_ui/material_ui.dart';

import '../wheel_axis_lock.dart';
import 'list_heading.dart';

/// A titled row of cards that scrolls sideways.
class CardReel extends StatelessWidget {
  const CardReel({super.key, required this.title, required this.cards});

  final String title;
  final List<Widget> cards;

  static const _height = 204.0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListHeading(title),
      SizedBox(
        height: _height,
        child: SingleChildScrollView(
          scrollDirection: .horizontal,
          child: WheelAxisLock(
            child: Padding(
              padding: const .symmetric(horizontal: 16),
              child: Row(
                crossAxisAlignment: .stretch,
                spacing: 12,
                children: cards,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
