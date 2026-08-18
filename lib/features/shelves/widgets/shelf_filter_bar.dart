import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';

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

  int get _selectedIndex {
    if (value == true) return 1;
    if (value == false) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['All', 'Active', 'Inactive'];
    final counts = [allCount, activeCount, inactiveCount];
    final selectedIndex = _selectedIndex;

    return Align(
      alignment: Alignment.centerLeft,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final barWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth.clamp(0.0, 300.0).toDouble()
              : 300.0;
          const barHeight = 58.0;

          return SizedBox(
            width: barWidth,
            height: barHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(barHeight / 2),
              child: ColoredBox(
                color: kRedLight,
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.hardEdge,
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeInOutCubic,
                      left: selectedIndex * (barWidth / 3),
                      width: barWidth / 3,
                      top: 0,
                      bottom: 0,
                      child: const ColoredBox(color: kRed),
                    ),
                    Row(
                      children: List.generate(3, (index) {
                        final selected = selectedIndex == index;
                        return Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                onChanged(
                                  index == 1
                                      ? true
                                      : index == 2
                                      ? false
                                      : null,
                                );
                              },
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CustomText(
                                      text: labels[index],
                                      fontSize: 13,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: selected ? Colors.white : kRed,
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 18,
                                      height: 18,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? Colors.white
                                            : Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: CustomText(
                                        text: '${counts[index]}',
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: kRed,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
