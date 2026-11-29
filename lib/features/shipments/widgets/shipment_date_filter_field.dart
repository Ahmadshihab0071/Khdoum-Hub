import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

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
        return PointerInterceptor(
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: kSacredOrange,
                onPrimary: kDeepNavy,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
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
        return PointerInterceptor(
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: kSacredOrange,
                onPrimary: kDeepNavy,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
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
        Text(
          widget.label.toUpperCase(),
          style: AppTextStyles.eyebrow(),
        ),
        const SizedBox(height: 7),
        Material(
          color: kField,
          shape: StadiumBorder(
            side: BorderSide(
              color: _expanded ? kDeepNavy : kFieldBorder,
              width: 1.5,
            ),
          ),
          child: InkWell(
            onTap: _toggleExpanded,
            customBorder: const StadiumBorder(),
            child: Container(
              height: 50,
              padding: const EdgeInsets.only(left: 18, right: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: kDeepNavy,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      displayText ?? 'Any time',
                      style: displayText == null
                          ? AppTextStyles.body(fontSize: 17, color: kMuted)
                          : AppTextStyles.strong(fontSize: 17),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (hasValue)
                    IconButton(
                      tooltip: 'Clear',
                      onPressed: _clear,
                      icon: const Icon(Icons.close_rounded, size: 18, color: kDeepNavy),
                    )
                  else
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: kDeepNavy,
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
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _QuickPickChip(
                        label: 'Yesterday',
                        selected:
                            _selectedQuickPick == DateFilterQuickPick.yesterday,
                        onTap: _selectYesterday,
                      ),
                      _QuickPickChip(
                        label: 'Today',
                        selected:
                            _selectedQuickPick == DateFilterQuickPick.today,
                        onTap: _selectToday,
                      ),
                      _QuickPickChip(
                        label: 'Tomorrow',
                        selected:
                            _selectedQuickPick == DateFilterQuickPick.tomorrow,
                        onTap: _selectTomorrow,
                      ),
                      _QuickPickChip(
                        label: 'Pick a date & time',
                        selected:
                            _selectedQuickPick == DateFilterQuickPick.custom,
                        onTap: _selectCustom,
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
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? kDeepNavy : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? kDeepNavy : kRowLine,
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppTextStyles.label(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ).copyWith(color: selected ? kCream : kDeepNavy),
            ),
          ),
        ),
      ),
    );
  }
}
