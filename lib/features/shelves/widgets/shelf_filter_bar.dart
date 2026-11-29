import 'package:flutter/material.dart';

import '../../../core/widgets/khdoum_ui.dart';

/// All / Active / Inactive filter shown as the three stat tiles.
class ShelfFilterBar extends StatelessWidget {
  const ShelfFilterBar({
    super.key,
    required this.value,
    required this.onChanged,
    required this.allCount,
    required this.activeCount,
    required this.inactiveCount,
  });

  final bool? value;
  final ValueChanged<bool?> onChanged;
  final int allCount;
  final int activeCount;
  final int inactiveCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Filter shelves by status',
      child: StatTileRow(
        tiles: [
          StatTile(
            tone: TileTone.orange,
            icon: (c) => ShelfGlyph(size: 18, color: c),
            value: '$allCount',
            label: 'All shelves',
            selected: value == null,
            onTap: () => onChanged(null),
          ),
          StatTile(
            tone: TileTone.navy,
            icon: (c) => Icon(Icons.check_rounded, color: c, size: 18),
            value: '$activeCount',
            label: 'Active',
            selected: value == true,
            onTap: () => onChanged(true),
          ),
          StatTile(
            tone: TileTone.sand,
            icon: (c) => Icon(Icons.close_rounded, color: c, size: 18),
            value: '$inactiveCount',
            label: 'Inactive',
            selected: value == false,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}
