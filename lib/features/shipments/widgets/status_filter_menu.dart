import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/shipment_status_option.dart';
import '../providers/status_filter_search_provider.dart';

/// Opens the searchable status menu below [anchor]. Returns the chosen
/// status key (null = "All statuses"), or null record when dismissed.
Future<({String? statusKey})?> showStatusFilterMenu(
  BuildContext context, {
  required Rect anchor,
  required String? selectedStatusKey,
  required List<ShipmentStatusOption> statusOptions,
}) {
  return showGeneralDialog<({String? statusKey})>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Status filter',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 120),
    pageBuilder: (_, __, ___) => ChangeNotifierProvider(
      create: (_) => StatusFilterSearchProvider(statusOptions: statusOptions),
      child: _StatusFilterMenu(
        anchor: anchor,
        selectedStatusKey: selectedStatusKey,
      ),
    ),
    transitionBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class _StatusFilterMenu extends StatelessWidget {
  const _StatusFilterMenu({
    required this.anchor,
    required this.selectedStatusKey,
  });

  final Rect anchor;
  final String? selectedStatusKey;

  @override
  Widget build(BuildContext context) {
    final search = context.watch<StatusFilterSearchProvider>();
    final options = search.filteredOptions;
    final screen = MediaQuery.sizeOf(context);

    const margin = 16.0;
    final width = anchor.width < 280 ? 280.0 : anchor.width;
    final left = (anchor.left + width > screen.width - margin)
        ? (screen.width - margin - width).clamp(margin, double.infinity)
        : anchor.left;
    final top = anchor.bottom + 6;
    final availableHeight = screen.height - top - margin;
    final maxHeight = availableHeight < 200 ? 200.0 : availableHeight;

    return Stack(
      children: [
        Positioned(
          left: left.toDouble(),
          top: top,
          width: width,
          child: PointerInterceptor(
            child: Material(
              color: Colors.white,
              elevation: 8,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight > 520 ? 520 : maxHeight),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      child: DialogSearchField(
                        controller: search.searchController,
                        hint: 'Search statuses',
                        onChanged: search.setQuery,
                      ),
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(bottom: 8),
                        children: [
                          if (!search.isSearching)
                            _StatusMenuItem(
                              label: 'All statuses',
                              selected: selectedStatusKey == null,
                              onTap: () => Navigator.of(context).pop((statusKey: null)),
                            ),
                          ...options.map(
                            (status) => _StatusMenuItem(
                              label: status.label,
                              selected: status.statusKey == selectedStatusKey,
                              onTap: () => Navigator.of(context)
                                  .pop((statusKey: status.statusKey)),
                            ),
                          ),
                          if (search.isSearching && options.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 16,
                              ),
                              child: Text(
                                'No statuses found',
                                style: AppTextStyles.body(fontSize: 16, color: kMuted),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusMenuItem extends StatelessWidget {
  const _StatusMenuItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected ? kField : null,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.strong(fontSize: 17),
        ),
      ),
    );
  }
}
