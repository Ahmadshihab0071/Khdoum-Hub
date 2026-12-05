import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/maps_config.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/courier_model.dart';
import '../models/shipment_model.dart';
import '../models/shipment_status_option.dart';
import '../providers/hub_shipment_provider.dart';
import '../utils/status_update_requirements.dart';
import 'address_picker_dialog.dart';

/// Opens the "Assign courier" modal and returns the chosen courier's userId.
Future<String?> showCourierPickerDialog(
  BuildContext context, {
  required String trackingId,
  bool onward = false,
  String? destination,
}) {
  return showAppDialog<String>(
    context: context,
    builder: (_) => _CourierPickerDialog(
      trackingId: trackingId,
      onward: onward,
      destination: destination,
    ),
  );
}

/// Opens the "Update status" modal and returns the chosen status key, plus
/// the `reason` / `variables` the backend requires for that status.
Future<({String statusKey, String? reason, Map<String, dynamic>? variables})?> showStatusPickerDialog(
  BuildContext context, {
  required String trackingId,
  required List<ShipmentStatusOption> options,
  String? currentStatusLabel,
  ShipmentModel? shipment,
  List<GovernorateModel> governorates = const [],
}) {
  return showAppDialog<({String statusKey, String? reason, Map<String, dynamic>? variables})>(
    context: context,
    builder: (_) => _StatusPickerDialog(
      trackingId: trackingId,
      options: options,
      currentStatusLabel: currentStatusLabel,
      shipment: shipment,
      governorates: governorates,
    ),
  );
}

String courierInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  final second = parts.length > 1 ? parts[1].characters.first : '';
  return (first + second).toUpperCase();
}

String courierSubtitle(CourierModel courier) {
  final bits = <String>[
    if (courier.vehicleType.isNotEmpty && courier.vehicleType != 'Unknown') courier.vehicleType,
    if ((courier.phone ?? '').trim().isNotEmpty) courier.phone!.trim(),
  ];
  return bits.join(' · ');
}

/// Navy initials badge used for couriers.
class CourierBadge extends StatelessWidget {
  const CourierBadge({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kDeepNavy,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        courierInitials(name),
        style: AppTextStyles.heading(fontSize: 19, color: kCream),
      ),
    );
  }
}

class _CourierPickerDialog extends StatefulWidget {
  const _CourierPickerDialog({
    required this.trackingId,
    required this.onward,
    this.destination,
  });

  final String trackingId;
  final bool onward;
  final String? destination;

  @override
  State<_CourierPickerDialog> createState() => _CourierPickerDialogState();
}

class _CourierPickerDialogState extends State<_CourierPickerDialog> {
  final _search = TextEditingController();
  String? _picked;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HubShipmentProvider>();
    final query = _search.text.trim().toLowerCase();
    final digits = query.replaceAll(RegExp(r'\D'), '');
    final couriers = provider.couriers.where((c) {
      if (query.isEmpty) return true;
      if (c.name.toLowerCase().contains(query)) return true;
      final phone = (c.phone ?? '').replaceAll(RegExp(r'\D'), '');
      return digits.isNotEmpty && phone.contains(digits);
    }).toList();

    final subtitle = [
      widget.trackingId,
      if ((widget.destination ?? '').trim().isNotEmpty) widget.destination!.trim(),
    ].join(' · ');

    Widget body;
    if (provider.isCourierLoading && provider.couriers.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator(color: kSacredOrange)),
      );
    } else if (couriers.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(
          provider.courierErrorMessage ?? 'No couriers found',
          textAlign: TextAlign.center,
          style: AppTextStyles.body(fontSize: 18, color: kMuted),
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: spaced(
          [
            for (final courier in couriers)
              OptionRow(
                leading: CourierBadge(name: courier.name),
                title: courier.name,
                subtitle: courierSubtitle(courier),
                selected: _picked == courier.id,
                onTap: () => setState(() => _picked = courier.id),
              ),
          ],
          8,
        ),
      );
    }

    return BrandDialog(
      title: widget.onward ? 'Onward courier' : 'Assign courier',
      subtitle: subtitle,
      icon: (c) => BrandIcon(AppAssets.couriers, color: c),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DialogSearchField(
            controller: _search,
            hint: 'Search couriers',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          body,
        ],
      ),
      footer: KButton(
        label: 'Confirm assignment',
        expand: true,
        icon: (c) => BrandIcon(AppAssets.checkCircle, color: c),
        onTap: _picked == null ? null : () => Navigator.of(context).pop(_picked),
      ),
    );
  }
}

class _StatusPickerDialog extends StatefulWidget {
  const _StatusPickerDialog({
    required this.trackingId,
    required this.options,
    this.currentStatusLabel,
    this.shipment,
    this.governorates = const [],
  });

  final String trackingId;
  final List<ShipmentStatusOption> options;
  final String? currentStatusLabel;
  final ShipmentModel? shipment;
  final List<GovernorateModel> governorates;

  @override
  State<_StatusPickerDialog> createState() => _StatusPickerDialogState();
}

class _StatusPickerDialogState extends State<_StatusPickerDialog> {
  final _search = TextEditingController();
  final _shelfId = TextEditingController();
  final _otherReason = TextEditingController();
  String? _picked;
  String? _reason;
  bool _isOtherReason = false;
  int? _delayMinutes;
  ({Map<String, dynamic> address, String label})? _address;

  @override
  void dispose() {
    _search.dispose();
    _shelfId.dispose();
    _otherReason.dispose();
    super.dispose();
  }

  void _pick(String statusKey) {
    if (_picked == statusKey) return;
    setState(() {
      _picked = statusKey;
      _reason = null;
      _isOtherReason = false;
      _delayMinutes = null;
      _address = null;
    });
  }

  Future<void> _openAddressPicker(ShipmentStatusOption option, {required bool pickup}) async {
    final location = pickup ? widget.shipment?.pickupLocation : widget.shipment?.dropOffLocation;
    final hasLocation = location != null && location.latitude != 0 && location.longitude != 0;
    final picked = await showAddressPickerDialog(
      context,
      title: option.label,
      initialLatitude: hasLocation ? location.latitude : MapsConfig.defaultLatitude,
      initialLongitude: hasLocation ? location.longitude : MapsConfig.defaultLongitude,
      governorates: widget.governorates,
    );
    if (!mounted || picked == null) return;
    setState(() => _address = picked);
  }

  Future<void> _confirm() async {
    final statusKey = _picked;
    if (statusKey == null) return;
    final option = widget.options.where((o) => o.statusKey == statusKey).firstOrNull;
    final requirement = option == null ? StatusRequirement.none : statusRequirementFor(option);

    switch (requirement) {
      case StatusRequirement.shelfId:
        final shelfId = _shelfId.text.trim();
        if (shelfId.isEmpty) {
          await showWarningAlert(context, text: 'Please enter the Shelf ID');
          return;
        }
        Navigator.of(context).pop((statusKey: statusKey, reason: null, variables: {'shelfId': shelfId}));
      case StatusRequirement.pickupDelay:
      case StatusRequirement.dropOffDelay:
        final reason = _isOtherReason ? _otherReason.text.trim() : (_reason ?? '');
        final minutes = _delayMinutes;
        if (reason.isEmpty || minutes == null) {
          await showWarningAlert(context, text: 'Please select a reason and delay duration');
          return;
        }
        final variables = delayVariables(minutes, pickup: requirement == StatusRequirement.pickupDelay);
        Navigator.of(context).pop((statusKey: statusKey, reason: reason, variables: variables));
      case StatusRequirement.pickupAddress:
      case StatusRequirement.dropOffAddress:
        final address = _address;
        if (address == null) {
          await showWarningAlert(context, text: 'Please select the new address on the map');
          return;
        }
        Navigator.of(context).pop((statusKey: statusKey, reason: null, variables: {'address': address.address}));
      case StatusRequirement.returnReason:
        final reason = _isOtherReason ? _otherReason.text.trim() : (_reason ?? '');
        if (reason.isEmpty) {
          await showWarningAlert(context, text: 'Please select a return reason');
          return;
        }
        Navigator.of(context).pop((statusKey: statusKey, reason: reason, variables: null));
      case StatusRequirement.none:
        Navigator.of(context).pop((statusKey: statusKey, reason: null, variables: null));
    }
  }

  Widget? _requirementFields(ShipmentStatusOption option) {
    switch (statusRequirementFor(option)) {
      case StatusRequirement.shelfId:
        return KField(
          label: 'Shelf ID',
          controller: _shelfId,
          hint: 'Enter Shelf ID',
        );
      case StatusRequirement.pickupAddress:
      case StatusRequirement.dropOffAddress:
        final pickup = statusRequirementFor(option) == StatusRequirement.pickupAddress;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel(pickup ? 'New pick up address' : 'New drop off address', color: kDeepNavy),
            const SizedBox(height: 6),
            Text(
              _address?.label ?? 'No address selected',
              style: AppTextStyles.body(fontSize: 17, color: _address == null ? kMuted : kDeepNavy),
            ),
            const SizedBox(height: 10),
            KButton(
              label: _address == null ? 'Select on map' : 'Change on map',
              tone: KButtonTone.navy,
              expand: true,
              icon: (c) => Icon(Icons.map_rounded, color: c, size: 20),
              onTap: () => _openAddressPicker(option, pickup: pickup),
            ),
          ],
        );
      case StatusRequirement.pickupDelay:
      case StatusRequirement.dropOffDelay:
        final reasons = delayReasonsFor(option);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel('Reason', color: kDeepNavy),
            const SizedBox(height: 8),
            ...spaced(
              [
                for (final reason in reasons)
                  OptionRow(
                    title: reason,
                    selected: !_isOtherReason && _reason == reason,
                    onTap: () => setState(() {
                      _reason = reason;
                      _isOtherReason = false;
                    }),
                  ),
                OptionRow(
                  title: 'Other',
                  selected: _isOtherReason,
                  onTap: () => setState(() {
                    _reason = null;
                    _isOtherReason = true;
                  }),
                ),
              ],
              8,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: _isOtherReason
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: KField(
                        label: 'Other reason',
                        controller: _otherReason,
                        hint: 'Enter reason',
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: 16),
            FieldLabel('Delay by', color: kDeepNavy),
            const SizedBox(height: 8),
            KSegmented<int?>(
              options: [for (final m in delayOptionsMinutes) (m, '$m min')],
              value: _delayMinutes,
              onChanged: (m) => setState(() => _delayMinutes = m),
            ),
          ],
        );
      case StatusRequirement.returnReason:
        final reasons = returnReasonsFor(option, widget.currentStatusLabel);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel('Return reason', color: kDeepNavy),
            const SizedBox(height: 8),
            ...spaced(
              [
                for (final reason in reasons)
                  OptionRow(
                    title: reason,
                    selected: !_isOtherReason && _reason == reason,
                    onTap: () => setState(() {
                      _reason = reason;
                      _isOtherReason = false;
                    }),
                  ),
                OptionRow(
                  title: 'Other',
                  selected: _isOtherReason,
                  onTap: () => setState(() {
                    _reason = null;
                    _isOtherReason = true;
                  }),
                ),
              ],
              8,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: _isOtherReason
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: KField(
                        label: 'Other reason',
                        controller: _otherReason,
                        hint: 'Enter reason',
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        );
      case StatusRequirement.none:
        return null;
    }
  }

  bool _isCurrent(ShipmentStatusOption option) {
    final current = (widget.currentStatusLabel ?? '').trim().toLowerCase();
    if (current.isEmpty) return false;
    return option.label.trim().toLowerCase() == current ||
        option.statusKey.trim().toLowerCase() == current;
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final options = widget.options
        .where((o) => query.isEmpty || o.label.toLowerCase().contains(query))
        .toList();
    final current = widget.currentStatusLabel;

    return BrandDialog(
      title: 'Update status',
      subtitle: [
        widget.trackingId,
        if ((current ?? '').trim().isNotEmpty) 'Now: ${current!.trim()}',
      ].join(' · '),
      icon: (c) => Icon(Icons.timeline_rounded, color: c, size: 22),
      header: DialogSearchField(
        controller: _search,
        hint: 'Search statuses',
        onChanged: (_) => setState(() {}),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel('New status', color: kDeepNavy),
          const SizedBox(height: 10),
          if (options.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No status options available',
                textAlign: TextAlign.center,
                style: AppTextStyles.body(fontSize: 18, color: kMuted),
              ),
            )
          else
            ...spaced(
              [
                for (final option in options)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OptionRow(
                        title: option.label,
                        subtitle: _isCurrent(option) ? 'Current status' : null,
                        enabled: !_isCurrent(option),
                        selected: _picked == option.statusKey,
                        onTap: () => _pick(option.statusKey),
                      ),
                      if (statusRequirementFor(option) != StatusRequirement.none)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          alignment: Alignment.topCenter,
                          child: _picked == option.statusKey
                              ? Padding(
                                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                                  child: _requirementFields(option),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                    ],
                  ),
              ],
              8,
            ),
        ],
      ),
      footer: KButton(
        label: 'Confirm update',
        expand: true,
        icon: (c) => BrandIcon(AppAssets.checkCircle, color: c),
        onTap: _picked == null ? null : _confirm,
      ),
    );
  }
}
