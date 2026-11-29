import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';

/// Pill button used across the shelf screens (orange with navy text by
/// default). [color] overrides the fill; text turns cream on dark fills.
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
    final background = color ?? kSacredOrange;
    final foreground =
        background.computeLuminance() < 0.25 ? kCream : kDeepNavy;
    final OutlinedBorder shape = radius == null
        ? const StadiumBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius!));

    return SizedBox(
      width: width,
      height: height ?? 50,
      child: Material(
        color: isLoading ? background.withValues(alpha: 0.75) : background,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding ?? 24,
              vertical: verticalPadding ?? 0,
            ),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: foreground,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: foreground, size: iconSize ?? 20),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label(
                              fontSize: titleSize ?? 18,
                              fontWeight: titleWeight ?? FontWeight.w700,
                            ).copyWith(color: foreground),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
