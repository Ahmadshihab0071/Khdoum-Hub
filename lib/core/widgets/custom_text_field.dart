import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/colors.dart';
import '../theme/text_styles.dart';

/// Pill text field on the light "field" fill used in white cards.
class CustomTextField extends StatelessWidget {
  final String hintText;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final double? height;
  final Color? borderColor;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final bool enabled;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;

  const CustomTextField({
    super.key,
    required this.hintText,
    this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.height,
    this.borderColor,
    this.onChanged,
    this.onEditingComplete,
    this.enabled = true,
    this.inputFormatters,
    this.maxLength,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: 1.5),
        );

    return SizedBox(
      height: height ?? 50,
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        enabled: enabled,
        onChanged: onChanged,
        onEditingComplete: onEditingComplete,
        inputFormatters: inputFormatters,
        maxLength: maxLength,
        cursorColor: kDeepNavy,
        style: AppTextStyles.body(color: kTextDark),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.hint(),
          counterText: maxLength != null ? '' : null,
          enabledBorder: border(borderColor ?? kFieldBorder),
          focusedBorder: border(kDeepNavy),
          disabledBorder: border(borderColor ?? kFieldBorder),
          filled: true,
          fillColor: kField,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }
}
