import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/utils/app_alerts.dart';

Future<void> runShelfAction({
  required BuildContext context,
  required Future<bool> Function() action,
  required String successMessage,
  required VoidCallback navigateBack,
  String? Function()? resolveErrorMessage,
}) async {
  showAppDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: CircularProgressIndicator(color: kSacredOrange),
    ),
  );

  var success = false;
  String? caughtError;
  try {
    success = await action();
  } catch (error) {
    caughtError = error.toString().replaceFirst('Exception: ', '');
  }

  if (!context.mounted) {
    return;
  }
  Navigator.of(context, rootNavigator: true).pop();

  if (success) {
    await showSuccessAlert(
      context,
      text: successMessage,
      onConfirm: navigateBack,
    );
    return;
  }

  final message = caughtError ??
      resolveErrorMessage?.call() ??
      'Something went wrong. Please try again.';

  if (!context.mounted) {
    return;
  }
  await showErrorAlert(context, text: message);
}

Future<void> showShelfWarning(BuildContext context, String text) {
  return showWarningAlert(context, text: text);
}
