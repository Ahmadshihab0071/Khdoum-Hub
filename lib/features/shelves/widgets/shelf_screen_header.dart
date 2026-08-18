import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';

class ShelfScreenHeader extends StatelessWidget {
  const ShelfScreenHeader({
    super.key,
    required this.title,
    required this.hubName,
    required this.onBack,
  });

  final String title;
  final String hubName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 700;
    final isCompact = width < 1345;

    return Row(
      children: [
        GestureDetector(
          onTap: onBack,
          child: Icon(
            Icons.arrow_back_ios,
            size: 20,
            color: Colors.grey.withValues(alpha: 0.6),
          ),
        ),
        SizedBox(width: isMobile ? 20 : 10),
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: kBorder),
            color: kOffWhite,
          ),
          child: const Icon(Icons.person, color: kGray, size: 18),
        ),
        SizedBox(width: isMobile ? 20 : 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomText(
                text: title,
                fontSize: isCompact ? 20 : 35,
                fontWeight: FontWeight.w600,
              ),
              CustomText(
                text: hubName,
                fontSize: isCompact ? 10 : 20,
                fontWeight: FontWeight.w700,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
