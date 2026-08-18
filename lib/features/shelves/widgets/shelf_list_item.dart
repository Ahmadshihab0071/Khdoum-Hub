import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';
import '../models/shelf_model.dart';
import 'shelf_pill_button.dart';

class ShelfListItem extends StatelessWidget {
  const ShelfListItem({
    super.key,
    required this.shelf,
    required this.onTap,
  });

  final ShelfModel shelf;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final isCompact = MediaQuery.sizeOf(context).width < 1345;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: isCompact ? 10 : 5,
          horizontal: isCompact ? 20 : 50,
        ),
        decoration: BoxDecoration(
          color: shelf.isActive
              ? kGray.withValues(alpha: 0.1)
              : kRed.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _cell(shelf.name, isMobile),
            if (!isMobile) const SizedBox(width: 10),
            _cell(shelf.rackNumber, isMobile),
            if (!isMobile) const SizedBox(width: 10),
            _cell(shelf.rowNumber, isMobile),
            if (!isMobile) const SizedBox(width: 10),
            ShelfPillButton(
              title: 'Edit',
              horizontalPadding: isMobile ? 25 : 40,
              verticalPadding: 5,
              titleSize: isMobile ? 10 : 15,
              titleWeight: FontWeight.w600,
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(String value, bool isMobile) {
    return Expanded(
      child: CustomText(
        text: value,
        fontSize: isMobile ? 10 : 16,
      ),
    );
  }
}

class ShelfTableHeader extends StatelessWidget {
  const ShelfTableHeader({super.key, required this.onExport});

  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final isCompact = MediaQuery.sizeOf(context).width < 1345;

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isCompact ? 10 : 5,
        horizontal: isCompact ? 20 : 50,
      ),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        border: Border(bottom: BorderSide(color: kGray)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _headerCell('Name', isMobile),
          if (!isMobile) const SizedBox(width: 10),
          _headerCell('Rack', isMobile),
          if (!isMobile) const SizedBox(width: 10),
          _headerCell('Row', isMobile),
          if (!isMobile) const SizedBox(width: 10),
          ShelfPillButton(
            title: 'Export',
            horizontalPadding: isMobile ? 17 : 30,
            verticalPadding: 5,
            titleSize: isMobile ? 10 : 15,
            titleWeight: FontWeight.w600,
            onTap: onExport,
          ),
        ],
      ),
    );
  }

  Widget _headerCell(String label, bool isMobile) {
    if (isMobile) {
      return SizedBox(
        width: 70,
        child: CustomText(
          text: label,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    return Expanded(
      child: CustomText(
        text: label,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
