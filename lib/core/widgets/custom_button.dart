import 'package:flutter/material.dart';

import '../theme/colors.dart';
import 'custom_text.dart';

class CustomButton extends StatelessWidget {
  final String title;
  final double? height;
  final double? width;
  final Color? color;
  final Color? titleColor;
  final double? titleSize;
  final double? radius;
  final FontWeight? titleWeight;
  final VoidCallback? onTap;
  final bool isLoading;

  const CustomButton({
    super.key,
    required this.title,
    this.height,
    this.width,
    this.color,
    this.titleColor,
    this.titleSize,
    this.titleWeight,
    this.onTap,
    this.radius,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(radius ?? 20),
      child: Container(
        height: height ?? 70,
        width: width,
        decoration: BoxDecoration(
          color: (isLoading ? (color ?? kRed).withValues(alpha: 0.7) : color) ?? kRed,
          borderRadius: BorderRadius.circular(radius ?? 20),
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: titleColor ?? Colors.white,
                  ),
                )
              : CustomText(
                  text: title,
                  color: titleColor ?? Colors.white,
                  fontSize: titleSize ?? 20,
                  fontWeight: titleWeight ?? FontWeight.w700,
                ),
        ),
      ),
    );
  }
}

class CustomOutlinedButton extends StatelessWidget {
  final String title;
  final double? height;
  final double? width;
  final VoidCallback? onTap;
  final bool isLoading;

  const CustomOutlinedButton({
    super.key,
    required this.title,
    this.height,
    this.width,
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = !isLoading && onTap != null;
    final accent = enabled ? kRed : kRed.withValues(alpha: 0.5);

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: height ?? 52,
        width: width,
        decoration: BoxDecoration(
          border: Border.all(color: accent),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: kRed),
                )
              : CustomText(
                  text: title,
                  color: accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ),
    );
  }
}
