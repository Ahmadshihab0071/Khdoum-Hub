import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/widgets/khdoum_ui.dart';

/// Back button · orange shelf badge · two-tone title · subtitle.
///
/// [title] is shown as "SHELF <title>" in orange + navy unless [accent] is
/// given, in which case it reads "<title> <accent>".
class ShelfScreenHeader extends StatelessWidget {
  const ShelfScreenHeader({
    super.key,
    required this.title,
    required this.hubName,
    required this.onBack,
    this.accent,
    this.prefix = 'Shelf',
    this.subtitle,
  });

  final String title;
  final String hubName;
  final VoidCallback onBack;
  final String? accent;
  final String prefix;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = width < KBreakpoints.phone
        ? 32.0
        : width < KBreakpoints.tablet
            ? 42.0
            : 50.0;

    final spans = accent != null
        ? [
            TextSpan(text: title.toUpperCase()),
            TextSpan(
              text: ' ${accent!.toUpperCase()}',
              style: const TextStyle(color: kSacredOrange),
            ),
          ]
        : [
            TextSpan(
              text: '${prefix.toUpperCase()} ',
              style: const TextStyle(color: kSacredOrange),
            ),
            TextSpan(text: title.toUpperCase()),
          ];

    return Row(
      children: [
        BackSquareButton(onTap: onBack, tooltip: 'Back to shelves'),
        const SizedBox(width: 18),
        const InitialAvatar(
          size: 64,
          child: ShelfGlyph(size: 28, color: Colors.white),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(children: spans),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.heading(fontSize: size),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                subtitle!,
              ] else if (hubName.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  hubName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(fontSize: 15, color: kMuted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
