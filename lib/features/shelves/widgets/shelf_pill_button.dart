import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';

class ShelfPillButton extends StatelessWidget {
  const ShelfPillButton({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.color,
    this.width,
    this.height,
    this.horizontalPadding,
    this.verticalPadding,
    this.titleSize,
    this.titleWeight,
    this.iconSize,
    this.radius,
    this.isLoading = false,
  });

  final String title;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;
  final double? width;
  final double? height;
  final double? horizontalPadding;
  final double? verticalPadding;
  final double? titleSize;
  final FontWeight? titleWeight;
  final double? iconSize;
  final double? radius;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final background = color ?? kRed;
    final hasIcon = icon != null;

    return InkWell(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: height,
        width: width,
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding ?? (isMobile ? 15 : 25),
          vertical: verticalPadding ?? (isMobile ? 8 : 10),
        ),
        decoration: BoxDecoration(
          color: isLoading ? background.withValues(alpha: 0.7) : background,
          borderRadius: BorderRadius.circular(radius ?? 20),
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : hasIcon
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      color: Colors.white,
                      size: iconSize ?? (isMobile ? 13 : 22),
                    ),
                    SizedBox(width: isMobile ? 7 : 10),
                    CustomText(
                      text: title,
                      color: Colors.white,
                      fontSize: titleSize ?? (isMobile ? 11 : 16),
                      fontWeight: titleWeight ?? FontWeight.w600,
                    ),
                  ],
                )
              : CustomText(
                  text: title,
                  color: Colors.white,
                  fontSize: titleSize ?? (isMobile ? 16 : 20),
                  fontWeight: titleWeight ?? FontWeight.w700,
                ),
        ),
      ),
    );
  }
}
