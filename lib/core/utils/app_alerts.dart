import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../theme/colors.dart';
import '../theme/text_styles.dart';
import '../widgets/khdoum_ui.dart';

/// Success feedback is a navy toast (no dialog to dismiss). [onConfirm] runs
/// straight away so flows that used to wait for "Okay" continue at once.
Future<void> showSuccessAlert(
  BuildContext context, {
  required String text,
  String? title,
  VoidCallback? onConfirm,
}) async {
  showBrandToast(context, text);
  onConfirm?.call();
}

Future<void> showErrorAlert(
  BuildContext context, {
  required String text,
  String? title,
}) {
  return _showBrandAlert(
    context,
    title: title ?? 'Something went wrong',
    text: text,
    icon: Icons.error_outline_rounded,
    iconBackground: kSignalOrange,
  );
}

/// Error dialog with an extra action button. Returns true when [actionLabel]
/// is tapped, false when closed with "Cancel" or by tapping outside.
Future<bool> showErrorAlertWithAction(
  BuildContext context, {
  required String text,
  required String actionLabel,
  String? title,
}) async {
  final result = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => BrandDialog(
      title: title ?? 'Something went wrong',
      maxWidth: 460,
      iconBackground: kSignalOrange,
      icon: (color) => Icon(Icons.error_outline_rounded, color: color, size: 22),
      body: Text(text, style: AppTextStyles.body(fontSize: 19, color: kDeepNavy)),
      footer: Row(
        children: [
          KButton(
            label: 'Cancel',
            tone: KButtonTone.white,
            onTap: () => Navigator.of(dialogContext).pop(false),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: KButton(
              label: actionLabel,
              expand: true,
              onTap: () => Navigator.of(dialogContext).pop(true),
            ),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

Future<void> showWarningAlert(
  BuildContext context, {
  required String text,
  String? title,
}) {
  return _showBrandAlert(
    context,
    title: title ?? 'Check this',
    text: text,
    icon: Icons.info_outline_rounded,
    iconBackground: kSacredOrange,
  );
}

/// Shows a dialog that remains clickable above platform views (e.g. map iframes).
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor ?? kDialogBarrier,
    builder: (dialogContext) => PointerInterceptor(
      child: builder(dialogContext),
    ),
  );
}

Future<void> _showBrandAlert(
  BuildContext context, {
  required String title,
  required String text,
  required IconData icon,
  required Color iconBackground,
}) {
  return showAppDialog<void>(
    context: context,
    builder: (dialogContext) => BrandDialog(
      title: title,
      maxWidth: 460,
      iconBackground: iconBackground,
      icon: (color) => Icon(icon, color: color, size: 22),
      body: Text(text, style: AppTextStyles.body(fontSize: 19, color: kDeepNavy)),
      footer: KButton(
        label: 'Okay',
        expand: true,
        onTap: () => Navigator.of(dialogContext).pop(),
      ),
    ),
  );
}
