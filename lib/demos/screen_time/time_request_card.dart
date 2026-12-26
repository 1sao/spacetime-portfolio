import 'package:material_ui/material_ui.dart';

import 'dashboard_card.dart';
import 'screen_time_content.dart';

enum RequestAnswer { granted, declined }

/// The child's request for more time, or the parent's [answer] to it.
class TimeRequestCard extends StatelessWidget {
  const TimeRequestCard({
    super.key,
    required this.answer,
    required this.onAnswerChanged,
  });

  final RequestAnswer? answer;
  final ValueChanged<RequestAnswer?> onAnswerChanged;

  @override
  Widget build(BuildContext context) => switch (answer) {
    null => DashboardCard(
      title: ScreenTimeContent.request,
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            flex: 2,
            child: _SoftButton(
              label: ScreenTimeContent.declineRequest,
              onPressed: () => onAnswerChanged(.declined),
            ),
          ),
          Expanded(
            flex: 3,
            child: FilledButton(
              onPressed: () => onAnswerChanged(.granted),
              child: const Text(ScreenTimeContent.grantRequest),
            ),
          ),
        ],
      ),
    ),
    .granted => _AnswerCard(
      title: ScreenTimeContent.grantedTitle,
      detail: ScreenTimeContent.grantedDetail,
      onUndo: () => onAnswerChanged(null),
    ),
    .declined => _AnswerCard(
      title: ScreenTimeContent.declinedTitle,
      detail: ScreenTimeContent.declinedDetail,
      onUndo: () => onAnswerChanged(null),
    ),
  };
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({
    required this.title,
    required this.detail,
    required this.onUndo,
  });

  final String title;
  final String detail;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) => DashboardCard(
    title: title,
    child: Row(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        Expanded(
          child: Text(
            detail,
            style: TextStyle(
              color: ColorScheme.of(context).onSurfaceVariant,
              fontSize: 14,
              fontWeight: .w500,
            ),
          ),
        ),
        _SoftButton(label: ScreenTimeContent.undo, onPressed: onUndo),
      ],
    ),
  );
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.surfaceContainerHighest,
        foregroundColor: colors.onSurface,
      ),
      child: Text(label),
    );
  }
}
