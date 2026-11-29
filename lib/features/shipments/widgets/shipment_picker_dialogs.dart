import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/courier_model.dart';
import '../models/shipment_status_option.dart';
import '../providers/hub_shipment_provider.dart';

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

/// Opens the "Update status" modal and returns the chosen status key.
Future<String?> showStatusPickerDialog(
  BuildContext context, {
  required String trackingId,
  required List<ShipmentStatusOption> options,
  String? currentStatusLabel,
}) {
  return showAppDialog<String>(
    context: context,
    builder: (_) => _StatusPickerDialog(
      trackingId: trackingId,
      options: options,
      currentStatusLabel: currentStatusLabel,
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
  });

  final String trackingId;
  final List<ShipmentStatusOption> options;
  final String? currentStatusLabel;

  @override
  State<_StatusPickerDialog> createState() => _StatusPickerDialogState();
}

class _StatusPickerDialogState extends State<_StatusPickerDialog> {
  final _search = TextEditingController();
  String? _picked;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DialogSearchField(
            controller: _search,
            hint: 'Search statuses',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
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
                  OptionRow(
                    title: option.label,
                    subtitle: _isCurrent(option) ? 'Current status' : null,
                    enabled: !_isCurrent(option),
                    selected: _picked == option.statusKey,
                    onTap: () => setState(() => _picked = option.statusKey),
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
        onTap: _picked == null ? null : () => Navigator.of(context).pop(_picked),
      ),
    );
  }
}
