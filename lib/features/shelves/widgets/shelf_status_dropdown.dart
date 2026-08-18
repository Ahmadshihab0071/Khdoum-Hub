import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';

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
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    return SizedBox(
      width: width ?? (isMobile ? 170 : 250),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.pending_outlined,
            size: isMobile ? 20 : 28,
            color: kGray,
          ),
          const SizedBox(width: 10),
          Theme(
            data: Theme.of(context).copyWith(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isDense: true,
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
                dropdownColor: Colors.white,
                focusColor: Colors.transparent,
                style: const TextStyle(color: Colors.black, fontSize: 16),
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
                        child: CustomText(text: status),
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
