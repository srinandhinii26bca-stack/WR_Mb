import 'package:material_ui/material_ui.dart';

import '../core/theme/app_spacing.dart';

/// Displays a consistent floating SnackBar notification for success or error
/// feedback across the app.
void showAppNotification(
  BuildContext context,
  String message, {
  bool isError = false,
  Duration duration = const Duration(seconds: 3),
  SnackBarAction? action,
}) {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        backgroundColor: isError ? colorScheme.error : null,
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: isError ? colorScheme.onError : Colors.white,
              size: 18,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: isError
                    ? theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onError,
                      )
                    : null,
              ),
            ),
          ],
        ),
        action: action,
      ),
    );
}
