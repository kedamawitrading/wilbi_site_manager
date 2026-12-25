import 'package:flutter/material.dart';

enum AppAlertType { info, warning, error }

class AppAlert extends StatelessWidget {
  final String message;
  final AppAlertType type;
  final Widget? action;
  final TextAlign textAlign;

  const AppAlert({
    super.key,
    required this.message,
    this.type = AppAlertType.error,
    this.action,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (backgroundColor, foregroundColor, icon) = switch (type) {
      AppAlertType.info => (
        colorScheme.secondaryContainer,
        colorScheme.onSecondaryContainer,
        Icons.info_outline_rounded,
      ),
      AppAlertType.warning => (
        colorScheme.tertiaryContainer,
        colorScheme.onTertiaryContainer,
        Icons.warning_amber_rounded,
      ),
      AppAlertType.error => (
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
        Icons.error_outline_rounded,
      ),
    };

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foregroundColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message,
                    textAlign: textAlign,
                    style: TextStyle(color: foregroundColor),
                  ),
                  if (action != null) ...[
                    const SizedBox(height: 4),
                    Align(alignment: Alignment.centerRight, child: action!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
