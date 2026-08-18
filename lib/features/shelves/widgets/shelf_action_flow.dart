import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';

Future<void> runShelfAction({
  required BuildContext context,
  required Future<bool> Function() action,
  required String successMessage,
  required VoidCallback navigateBack,
  String? Function()? resolveErrorMessage,
}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: CircularProgressIndicator(color: kRed),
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
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          content: CustomText(text: successMessage, fontSize: 16),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                if (context.mounted) {
                  navigateBack();
                }
              },
              child: const CustomText(
                text: 'OK',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: kRed,
              ),
            ),
          ],
        );
      },
    );
    return;
  }

  final message = caughtError ??
      resolveErrorMessage?.call() ??
      'Something went wrong. Please try again.';

  if (!context.mounted) {
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.white,
        content: CustomText(text: message, fontSize: 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const CustomText(
              text: 'OK',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: kRed,
            ),
          ),
        ],
      );
    },
  );
}

Future<void> showShelfWarning(BuildContext context, String text) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.white,
        content: CustomText(text: text, fontSize: 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const CustomText(
              text: 'OK',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: kRed,
            ),
          ),
        ],
      );
    },
  );
}
