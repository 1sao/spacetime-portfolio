import 'package:material_ui/material_ui.dart';

class AndroidGestureBar extends StatelessWidget {
  const AndroidGestureBar({super.key, required this.size, required this.ink});

  final Size size;
  final Color ink;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: ink.withValues(alpha: 0.75),
        shape: const StadiumBorder(),
      ),
    ),
  );
}
