import 'package:material_ui/material_ui.dart';

/// Replaces [NavigationDestination], which draws its ripple and hover color
/// in wrong places when the drawn phone around the app is turned.
class AndroidNavigationTab extends StatelessWidget {
  const AndroidNavigationTab({
    super.key,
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

/// Takes taps on a whole [AndroidNavigationTab], and shows them on its pill.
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
            (referenceBox.size.width - AndroidNavigationTab._pillSize.width) /
                2,
            AndroidNavigationTab._pillTop,
          ) &
          AndroidNavigationTab._pillSize;
}
