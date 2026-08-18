import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';

enum DateFilterQuickPick { none, yesterday, today, tomorrow, custom }

class ShipmentDateFilterField extends StatefulWidget {
  const ShipmentDateFilterField({
    super.key,
    required this.label,
    this.date,
    this.time,
    required this.onChanged,
  });

  final String label;
  final DateTime? date;
  final TimeOfDay? time;
  final void Function(DateTime? date, TimeOfDay? time) onChanged;

  @override
  State<ShipmentDateFilterField> createState() =>
      _ShipmentDateFilterFieldState();
}

class _ShipmentDateFilterFieldState extends State<ShipmentDateFilterField> {
  static const _animationDuration = Duration(milliseconds: 180);

  bool _expanded = false;
  DateFilterQuickPick _selectedQuickPick = DateFilterQuickPick.none;

  @override
  void didUpdateWidget(covariant ShipmentDateFilterField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.date == null) {
      _selectedQuickPick = DateFilterQuickPick.none;
    } else if (widget.time != null) {
      _selectedQuickPick = DateFilterQuickPick.custom;
    } else {
      final today = _dateOnly(DateTime.now());
      final yesterday = _dateOnly(today.subtract(const Duration(days: 1)));
      final tomorrow = _dateOnly(today.add(const Duration(days: 1)));
      final selected = _dateOnly(widget.date!);
      if (selected == yesterday) {
        _selectedQuickPick = DateFilterQuickPick.yesterday;
      } else if (selected == today) {
        _selectedQuickPick = DateFilterQuickPick.today;
      } else if (selected == tomorrow) {
        _selectedQuickPick = DateFilterQuickPick.tomorrow;
      } else {
        _selectedQuickPick = DateFilterQuickPick.custom;
      }
    }
  }

  DateTime _dateOnly(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  String? _displayText() {
    if (widget.date == null) {
      return null;
    }

    final local = widget.date!.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final dateText = '${local.day} ${months[local.month - 1]} ${local.year}';

    if (widget.time == null) {
      return dateText;
    }

    final hour =
        widget.time!.hourOfPeriod == 0 ? 12 : widget.time!.hourOfPeriod;
    final minute = widget.time!.minute.toString().padLeft(2, '0');
    final period = widget.time!.period == DayPeriod.am ? 'AM' : 'PM';
    return '$dateText, $hour:$minute $period';
  }

  void _toggleExpanded() {
    setState(() => _expanded = !_expanded);
  }

  void _clear() {
    setState(() {
      _expanded = false;
      _selectedQuickPick = DateFilterQuickPick.none;
    });
    widget.onChanged(null, null);
  }

  void _selectYesterday() {
    final yesterday = _dateOnly(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    if (_selectedQuickPick == DateFilterQuickPick.yesterday) {
      _clear();
      return;
    }

    setState(() {
      _selectedQuickPick = DateFilterQuickPick.yesterday;
      _expanded = false;
    });
    widget.onChanged(yesterday, null);
  }

  void _selectToday() {
    final today = _dateOnly(DateTime.now());
    if (_selectedQuickPick == DateFilterQuickPick.today) {
      _clear();
      return;
    }

    setState(() {
      _selectedQuickPick = DateFilterQuickPick.today;
      _expanded = false;
    });
    widget.onChanged(today, null);
  }

  void _selectTomorrow() {
    final tomorrow = _dateOnly(DateTime.now().add(const Duration(days: 1)));
    if (_selectedQuickPick == DateFilterQuickPick.tomorrow) {
      _clear();
      return;
    }

    setState(() {
      _selectedQuickPick = DateFilterQuickPick.tomorrow;
      _expanded = false;
    });
    widget.onChanged(tomorrow, null);
  }

  Future<void> _selectCustom() async {
    if (_selectedQuickPick == DateFilterQuickPick.custom) {
      _clear();
      return;
    }

    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: widget.date ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: kRed,
              onPrimary: Colors.white,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (!mounted || pickedDate == null) {
      return;
    }

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: widget.time ?? TimeOfDay.fromDateTime(now),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: kRed,
              onPrimary: Colors.white,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (!mounted || pickedTime == null) {
      return;
    }

    setState(() {
      _selectedQuickPick = DateFilterQuickPick.custom;
      _expanded = false;
    });
    widget.onChanged(
      DateTime(pickedDate.year, pickedDate.month, pickedDate.day),
      pickedTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayText = _displayText();
    final hasValue = widget.date != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: _toggleExpanded,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kGray),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: kGray,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      displayText ?? widget.label,
                      style: displayText == null
                          ? AppTextStyles.hint(fontSize: 14)
                          : AppTextStyles.label(fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (hasValue)
                    GestureDetector(
                      onTap: _clear,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 18, color: kGray),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: _animationDuration,
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _QuickPickChip(
                              label: 'Yesterday',
                              selected: _selectedQuickPick ==
                                  DateFilterQuickPick.yesterday,
                              onTap: _selectYesterday,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickPickChip(
                              label: 'Today',
                              selected: _selectedQuickPick ==
                                  DateFilterQuickPick.today,
                              onTap: _selectToday,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickPickChip(
                              label: 'Tomorrow',
                              selected: _selectedQuickPick ==
                                  DateFilterQuickPick.tomorrow,
                              onTap: _selectTomorrow,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _QuickPickChip(
                        label: 'Custom',
                        selected:
                            _selectedQuickPick == DateFilterQuickPick.custom,
                        onTap: _selectCustom,
                        fullWidth: true,
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _QuickPickChip extends StatelessWidget {
  const _QuickPickChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? kRed.withValues(alpha: 0.12) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? kRed : kGray),
          ),
          alignment: fullWidth ? Alignment.center : null,
          child: Text(
            label,
            style: AppTextStyles.chip(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ).copyWith(color: selected ? kRed : kTextDark),
          ),
        ),
      ),
    );
  }
}
