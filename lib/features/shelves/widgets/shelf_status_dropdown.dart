import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/widgets/khdoum_ui.dart';

/// White pill status selector (Active / Suspended) with the pending icon.
class ShelfStatusDropdown extends StatelessWidget {
  const ShelfStatusDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.width,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final double? width;

  static const statuses = ['Active', 'Suspended'];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? 220,
      height: 50,
      padding: const EdgeInsets.only(left: 18, right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          BrandIcon(
            AppAssets.pending,
            size: 20,
            color: value == 'Active' ? kDeepNavy : kSignalOrange,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: statuses.contains(value) ? value : null,
                isExpanded: true,
                borderRadius: BorderRadius.circular(18),
                dropdownColor: Colors.white,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: kDeepNavy),
                style: AppTextStyles.strong(fontSize: 17),
                onChanged: enabled
                    ? (selected) {
                        if (selected != null) {
                          onChanged(selected);
                        }
                      }
                    : null,
                items: statuses
                    .map(
                      (status) => DropdownMenuItem<String>(
                        value: status,
                        child: Text(status, style: AppTextStyles.strong(fontSize: 17)),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
