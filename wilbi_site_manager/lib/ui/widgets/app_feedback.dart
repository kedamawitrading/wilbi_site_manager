import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

enum AppFeedbackType { success, info, warning, error }

class AppFeedback {
  const AppFeedback._();

  static void show(
    BuildContext context,
    String message, {
    AppFeedbackType type = AppFeedbackType.info,
    Duration duration = const Duration(seconds: 4),
  }) {
    final toastType = switch (type) {
      AppFeedbackType.success => ToastificationType.success,
      AppFeedbackType.info => ToastificationType.info,
      AppFeedbackType.warning => ToastificationType.warning,
      AppFeedbackType.error => ToastificationType.error,
    };

    toastification.show(
      context: context,
      type: toastType,
      style: ToastificationStyle.flat,
      alignment: Alignment.topCenter,
      autoCloseDuration: duration,
      title: Text(message),
    );
  }
}
