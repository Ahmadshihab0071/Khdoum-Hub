import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/widgets/custom_text.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/shipment_filter.dart';
import '../providers/hub_shipment_provider.dart';
import 'shipment_date_filter_field.dart';

Future<void> showShipmentFilterDialog(BuildContext context) {
  return showAppDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (context) => const ShipmentFilterDialog(),
  );
}

class ShipmentFilterDialog extends StatefulWidget {
  const ShipmentFilterDialog({super.key});

  @override
  State<ShipmentFilterDialog> createState() => _ShipmentFilterDialogState();
}

class _ShipmentFilterDialogState extends State<ShipmentFilterDialog> {
  late ShipmentFilter _draft;

  @override
  void initState() {
    super.initState();
    _draft = context.read<HubShipmentProvider>().shipmentFilter;
  }

  void _apply() {
    context.read<HubShipmentProvider>().applyShipmentFilter(_draft);
    Navigator.of(context).pop();
  }

  void _clearAll() {
    setState(() => _draft = ShipmentFilter.empty);
    context.read<HubShipmentProvider>().clearAllFilters();
    Navigator.of(context).pop();
  }

  int get _activeCount =>
      (_draft.pickupDate != null ? 1 : 0) +
      (_draft.dropoffDate != null ? 1 : 0) +
      (_draft.unassignedOnly ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    // When re-enabling country/governorate filters below, also restore:
    // final provider = context.watch<HubShipmentProvider>();

    return BrandDialog(
      title: 'Filter shipments',
      subtitle: _activeCount == 0 ? null : '$_activeCount active',
      maxWidth: 560,
      icon: (c) => Icon(Icons.filter_list_rounded, color: c, size: 22),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShipmentDateFilterField(
            label: 'Pickup date & time',
            date: _draft.pickupDate,
            time: _draft.pickupTime,
            onChanged: (date, time) {
              setState(() {
                _draft = _draft.copyWith(
                  pickupDate: date,
                  pickupTime: time,
                  clearPickupDate: date == null,
                  clearPickupTime: time == null,
                );
              });
            },
          ),
          const SizedBox(height: 18),
          ShipmentDateFilterField(
            label: 'Drop-off date & time',
            date: _draft.dropoffDate,
            time: _draft.dropoffTime,
            onChanged: (date, time) {
              setState(() {
                _draft = _draft.copyWith(
                  dropoffDate: date,
                  dropoffTime: time,
                  clearDropoffDate: date == null,
                  clearDropoffTime: time == null,
                );
              });
            },
          ),
          // Commented out — re-enable when country/governorate filters are needed:
          // const SizedBox(height: 18),
          // FilterSearchableDropdown(
          //   label: 'Departure country',
          //   value: _draft.departureCountry,
          //   options: provider.departureCountryOptions,
          //   onChanged: (value) {
          //     setState(() {
          //       _draft = value == null
          //           ? _draft.copyWith(clearDepartureCountry: true)
          //           : _draft.copyWith(departureCountry: value);
          //     });
          //   },
          // ),
          // const SizedBox(height: 18),
          // FilterSearchableDropdown(
          //   label: 'Arrival country',
          //   value: _draft.arrivalCountry,
          //   options: provider.arrivalCountryOptions,
          //   onChanged: (value) {
          //     setState(() {
          //       _draft = value == null
          //           ? _draft.copyWith(clearArrivalCountry: true)
          //           : _draft.copyWith(arrivalCountry: value);
          //     });
          //   },
          // ),
          // const SizedBox(height: 18),
          // FilterSearchableDropdown(
          //   label: 'Governorate',
          //   value: _draft.governorate,
          //   options: provider.governorateOptions,
          //   onChanged: (value) {
          //     setState(() {
          //       _draft = value == null
          //           ? _draft.copyWith(clearGovernorate: true)
          //           : _draft.copyWith(governorate: value);
          //     });
          //   },
          // ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: kField,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Show unassigned shipments only',
                    style: AppTextStyles.strong(fontSize: 18),
                  ),
                ),
                const SizedBox(width: 12),
                YesNoSwitch(
                  value: _draft.unassignedOnly,
                  onChanged: (value) {
                    setState(() {
                      _draft = _draft.copyWith(unassignedOnly: value);
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Row(
        children: [
          KButton(
            label: 'Clear all',
            tone: KButtonTone.white,
            onTap: _clearAll,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: KButton(
              label: 'Apply',
              expand: true,
              icon: (c) => BrandIcon(AppAssets.checkCircle, color: c),
              onTap: _apply,
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerSelection {
  const _PickerSelection(this.value);

  final String? value;
}

class FilterSearchableDropdown extends StatefulWidget {
  const FilterSearchableDropdown({
    super.key,
    required this.label,
    required this.options,
    required this.onChanged,
    this.value,
  });

  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  @override
  State<FilterSearchableDropdown> createState() =>
      _FilterSearchableDropdownState();
}

class _FilterSearchableDropdownState extends State<FilterSearchableDropdown> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openPicker() async {
    _searchController.clear();
    final selected = await showAppDialog<_PickerSelection>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final query = _searchController.text.trim().toLowerCase();
            final filtered = widget.options.where((option) {
              if (query.isEmpty) return true;
              return option.toLowerCase().contains(query);
            }).toList();

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                  maxWidth: 420,
                ),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  elevation: 8,
                  shadowColor: const Color(0x33000000),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: CustomText(
                                  text: widget.label,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.close, color: kTextDark),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: kBorder),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search ${widget.label.toLowerCase()}',
                              prefixIcon:
                                  const Icon(Icons.search, color: kGray),
                              filled: true,
                              fillColor: kBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: kGray),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: kGray),
                              ),
                            ),
                            onChanged: (_) => setDialogState(() {}),
                          ),
                        ),
                        ListTile(
                          title: Text(
                            'All',
                            style: AppTextStyles.label(fontSize: 14),
                          ),
                          trailing: widget.value == null
                              ? const Icon(Icons.check_rounded, color: kSignalOrange)
                              : null,
                          onTap: () => Navigator.pop(
                            context,
                            const _PickerSelection(null),
                          ),
                        ),
                        if (filtered.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'No options available',
                              style: AppTextStyles.hint(fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          ...filtered.map(
                            (option) => ListTile(
                              title: Text(
                                option,
                                style: AppTextStyles.label(fontSize: 14),
                              ),
                              trailing: widget.value == option
                                  ? const Icon(Icons.check_rounded, color: kSignalOrange)
                                  : null,
                              onTap: () => Navigator.pop(
                                context,
                                _PickerSelection(option),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || selected == null) return;
    widget.onChanged(selected.value);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kField,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: _openPicker,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: kFieldBorder, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: AppTextStyles.hint(fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.value ?? 'Select ${widget.label.toLowerCase()}',
                      style: widget.value == null
                          ? AppTextStyles.hint(fontSize: 14)
                          : AppTextStyles.label(fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (widget.value != null)
                GestureDetector(
                  onTap: () => widget.onChanged(null),
                  child: const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Icon(Icons.close, size: 18, color: kGray),
                  ),
                ),
              const Icon(Icons.keyboard_arrow_down, color: kGray),
            ],
          ),
        ),
      ),
    );
  }
}
