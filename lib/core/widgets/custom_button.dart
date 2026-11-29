import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/text_styles.dart';

/// Filled pill button (Sacred Orange with navy text by default).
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
  final Widget? trailing;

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
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final background = color ?? kSacredOrange;
    final foreground = titleColor ?? kDeepNavy;
    final OutlinedBorder shape = radius == null
        ? const StadiumBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius!));

    return SizedBox(
      height: height ?? 56,
      width: width,
      child: Material(
        color: isLoading ? background.withValues(alpha: 0.75) : background,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          child: Center(
            child: isLoading
                ? SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: foreground,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label(
                            fontSize: titleSize ?? 21,
                            fontWeight: titleWeight ?? FontWeight.w900,
                          ).copyWith(color: foreground),
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 10),
                        trailing!,
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Outlined navy pill button.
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
    final accent = enabled ? kDeepNavy : kDeepNavy.withValues(alpha: 0.45);

    return SizedBox(
      height: height ?? 50,
      width: width,
      child: Material(
        color: Colors.white,
        shape: StadiumBorder(side: BorderSide(color: accent, width: 2)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: accent),
                    )
                  : Text(
                      title,
                      style: AppTextStyles.strong(fontSize: 18, color: accent),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
