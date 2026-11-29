import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/shelf_model.dart';

/// Minimum table width before it scrolls sideways.
const double kShelfTableMinWidth = 680;

const _flexName = 26;
const _flexRack = 12;
const _flexRow = 12;
const _flexLevel = 12;
const _flexStatus = 16;
const _flexAction = 14;

/// One beige table row: avatar + name, rack, row, level, status tag, Edit.
class ShelfListItem extends StatefulWidget {
  const ShelfListItem({
    super.key,
    required this.shelf,
    required this.onTap,
    this.isLast = false,
  });

  final ShelfModel shelf;
  final VoidCallback onTap;
  final bool isLast;

  @override
  State<ShelfListItem> createState() => _ShelfListItemState();
}

class _ShelfListItemState extends State<ShelfListItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final shelf = widget.shelf;
    final rack = shelf.rackNumber.trim();
    final badge = rack.isEmpty
        ? (shelf.name.isEmpty ? '?' : shelf.name.characters.first)
        : rack.characters.take(2).toString();
    final level = (shelf.levelNumber ?? '').trim();
    final cell = AppTextStyles.body(fontSize: 17, color: kDeepNavy)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          decoration: BoxDecoration(
            color: _hover ? kRowHover : kRowFill,
            border: widget.isLast
                ? null
                : const Border(bottom: BorderSide(color: kRowLine)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: _flexName,
                child: Row(
                  children: [
                    InitialAvatar(
                      size: 34,
                      child: Text(
                        badge.toUpperCase(),
                        style: AppTextStyles.heading(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        shelf.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.strong(fontSize: 18),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(flex: _flexRack, child: Text(_dash(shelf.rackNumber), style: cell)),
              Expanded(flex: _flexRow, child: Text(_dash(shelf.rowNumber), style: cell)),
              Expanded(flex: _flexLevel, child: Text(_dash(level), style: cell)),
              Expanded(
                flex: _flexStatus,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: KTag(
                    shelf.isActive ? 'Active' : 'Inactive',
                    tone: shelf.isActive ? TagTone.navy : TagTone.orange,
                  ),
                ),
              ),
              Expanded(
                flex: _flexAction,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Semantics(
                    button: true,
                    label: 'Edit ${shelf.name}',
                    child: Material(
                      color: Colors.white,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        onTap: widget.onTap,
                        customBorder: const StadiumBorder(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 7),
                          child: Text('Edit', style: AppTextStyles.strong(fontSize: 16)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Navy header row with orange column labels.
class ShelfTableHeader extends StatelessWidget {
  const ShelfTableHeader({super.key, this.onExport});

  /// Kept for older call sites; Export now lives in the page toolbar.
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.eyebrow(fontSize: 12, color: kSacredOrange);
    Widget col(int flex, String text) => Expanded(
          flex: flex,
          child: Text(text.toUpperCase(), style: style),
        );
    return Container(
      color: kDeepNavy,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          col(_flexName, 'Name'),
          col(_flexRack, 'Rack'),
          col(_flexRow, 'Row'),
          col(_flexLevel, 'Level'),
          col(_flexStatus, 'Status'),
          const Expanded(flex: _flexAction, child: SizedBox()),
        ],
      ),
    );
  }
}

String _dash(String? value) {
  final v = (value ?? '').trim();
  return v.isEmpty ? '—' : v;
}
