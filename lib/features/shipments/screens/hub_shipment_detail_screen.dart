import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/utils/barcode_printer.dart';
import '../../../core/widgets/khdoum_top_bar.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/shipment_model.dart';
import '../models/shipment_status_option.dart';
import '../providers/hub_shipment_provider.dart';
import '../utils/tracking_status_display_label.dart';
import '../widgets/shipment_barcode_display.dart';
import '../widgets/shipment_detail_map_panel.dart';
import '../widgets/shipment_picker_dialogs.dart';

class HubShipmentDetailScreen extends StatefulWidget {
  final String trackingId;

  const HubShipmentDetailScreen({super.key, required this.trackingId});

  @override
  State<HubShipmentDetailScreen> createState() => _HubShipmentDetailScreenState();
}

enum _InlineAction { updateStatus, assignCourier }

class _HubShipmentDetailScreenState extends State<HubShipmentDetailScreen> {
  final GlobalKey _routeCardKey = GlobalKey();
  bool _blockMapGestures = false;
  bool _isSubmitting = false;
  _InlineAction? _submittingAction;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<HubShipmentProvider>();
      provider.fetchShipmentDetail(widget.trackingId);
      if (provider.couriers.isEmpty) {
        provider.fetchCouriers();
      }
      if (provider.statusOptions.isEmpty) {
        provider.fetchStatusOptions();
      }
    });
  }

  void _setPanelOpen(bool isOpen) {
    if (mounted) setState(() => _blockMapGestures = isOpen);
  }

  // ---------------------------------------------------------------------------
  // Status / courier flows (unchanged behaviour, new modals)
  // ---------------------------------------------------------------------------

  Future<void> _openStatusMenu(HubShipmentProvider provider) async {
    if (_isSubmitting) return;

    if (provider.statusOptions.isEmpty) {
      await provider.fetchStatusOptions();
      if (!mounted) return;
    }

    if (provider.statusOptions.isEmpty) {
      _showEmptyOptionsMessage('No status options available');
      return;
    }

    if (provider.governorates.isEmpty) {
      await provider.fetchGovernorates();
      if (!mounted) return;
    }

    final shipment = provider.getShipmentById(widget.trackingId);
    _setPanelOpen(true);
    final selected = await showStatusPickerDialog(
      context,
      trackingId: widget.trackingId,
      options: provider.statusOptions,
      currentStatusLabel: shipment == null ? null : _statusLabel(shipment),
      shipment: shipment,
      governorates: provider.governorates,
    );
    _setPanelOpen(false);
    if (!mounted || selected == null) return;

    final selectedOption = provider.statusOptions.where((option) => option.statusKey == selected.statusKey).firstOrNull;

    if (selectedOption != null && _isOnwardCourierAssignStatus(selectedOption)) {
      final courierId = await _pickCourierId(provider, onward: _isOnwardStatus(selectedOption));
      if (courierId == null) return;
      await _assignCourier(courierId);
      return;
    }

    await _updateStatus(
      selected.statusKey,
      reason: selected.reason,
      variables: selected.variables,
    );
  }

  Future<void> _openCourierMenu(HubShipmentProvider provider) async {
    if (_isSubmitting) return;

    final shipment = provider.getShipmentById(widget.trackingId);

    final selected = await _pickCourierId(provider, onward: shipment != null && _isShipmentDeliveredForOnward(shipment));
    if (selected != null) {
      await _assignCourier(selected);
    }
  }

  Future<String?> _pickCourierId(HubShipmentProvider provider, {bool onward = false}) async {
    if (provider.couriers.isEmpty) {
      await provider.fetchCouriers();
      if (!mounted) return null;
    }

    if (provider.couriers.isEmpty) {
      _showEmptyOptionsMessage('No couriers available');
      return null;
    }

    final shipment = provider.getShipmentById(widget.trackingId);
    _setPanelOpen(true);
    final picked = await showCourierPickerDialog(
      context,
      trackingId: widget.trackingId,
      onward: onward,
      destination: shipment?.dropOffGovernorate,
    );
    _setPanelOpen(false);
    return picked;
  }

  bool _isOnwardCourierAssignStatus(ShipmentStatusOption status) {
    final key = status.statusKey.toLowerCase();
    final label = status.label.toLowerCase();
    if (key.contains('awaiting') || label.contains('awaiting')) {
      return false;
    }
    final combined = '$key $label';
    // Only "courier assigned" statuses open the courier picker; all other
    // statuses (including onward ones) are standard status updates.
    return combined.contains('courier') && combined.contains('assign');
  }

  bool _isOnwardStatus(ShipmentStatusOption status) =>
      '${status.statusKey} ${status.label}'.toLowerCase().contains('onward');

  bool _isShipmentDeliveredForOnward(ShipmentModel shipment) {
    final status = shipment.status.toLowerCase();
    if (status.contains('awaiting') && status.contains('onward')) {
      return true;
    }
    if (status.contains('received at hub')) {
      return true;
    }
    if (status.contains('delivered') && status.contains('hub')) {
      return true;
    }
    return false;
  }

  bool _isCourierAssigned(ShipmentModel shipment, HubShipmentProvider provider) {
    if (_courierLabel(shipment, provider) != 'Unassigned') {
      return true;
    }

    final courierId = shipment.assignedCourierId;
    if (courierId != null && courierId.isNotEmpty) {
      return true;
    }

    final courier = shipment.assignedCourier;
    if (courier != null && courier.userId.isNotEmpty) {
      return true;
    }

    return false;
  }

  void _showEmptyOptionsMessage(String message) {
    showWarningAlert(context, text: message);
  }

  Future<void> _assignCourier(String? courierId, {bool allowOutstandingBalance = false}) async {
    if (courierId == null || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _submittingAction = _InlineAction.assignCourier;
    });

    final provider = context.read<HubShipmentProvider>();
    final success = await provider.confirmAssignCourier(
      trackingId: widget.trackingId,
      courierId: courierId,
      allowOutstandingBalance: allowOutstandingBalance,
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      _submittingAction = null;
    });

    if (success) {
      await showSuccessAlert(context, text: 'Courier assigned');
      return;
    }

    final outstandingBalance = provider.courierOutstandingBalance;
    if (outstandingBalance != null && !allowOutstandingBalance) {
      final makeExempt = await showErrorAlertWithAction(
        context,
        title: 'Outstanding balance',
        text: 'This courier has an outstanding balance of ${outstandingBalance.toStringAsFixed(3)} JD.\n\n'
            'You can make an exemption for this shipment only. '
            'Their other shipments stay blocked until the balance is settled.',
        actionLabel: 'Make exempt this time',
      );
      if (!mounted || !makeExempt) return;
      await _assignCourier(courierId, allowOutstandingBalance: true);
      return;
    }

    final errorMessage = provider.errorMessage;
    if (errorMessage != null) {
      await showErrorAlert(context, text: errorMessage);
    }
  }

  /// [actionKey] (address-change statuses) is sent instead of [statusKey].
  Future<void> _updateStatus(String? statusKey, {String? actionKey, String? reason, Map<String, dynamic>? variables}) async {
    if (statusKey == null || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _submittingAction = _InlineAction.updateStatus;
    });

    final provider = context.read<HubShipmentProvider>();
    final success = await provider.confirmUpdateStatus(
      trackingId: widget.trackingId,
      statusKey: actionKey == null ? statusKey : null,
      actionKey: actionKey,
      reason: reason,
      variables: variables,
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      _submittingAction = null;
    });

    if (success) {
      await showSuccessAlert(context, text: 'Status updated');
      return;
    }

    final errorMessage = provider.errorMessage;
    if (errorMessage != null) {
      await showErrorAlert(context, text: errorMessage);
    }
  }

  // ---------------------------------------------------------------------------
  // Labels
  // ---------------------------------------------------------------------------

  String _statusLabel(ShipmentModel shipment) {
    final label = trackingStatusDisplayLabel(shipment.status);
    return label.isNotEmpty ? label : shipment.status;
  }

  String _courierLabel(ShipmentModel shipment, HubShipmentProvider provider) {
    final courier = shipment.assignedCourier;
    if (courier != null && courier.name.isNotEmpty && courier.name != 'Unknown') {
      if (courier.vehicleType != 'Unknown' && courier.vehicleType.isNotEmpty) {
        return '${courier.name} (${courier.vehicleType})';
      }
      return courier.name;
    }

    return provider.courierDisplayName(shipment.assignedCourierId);
  }

  String _courierName(ShipmentModel shipment, HubShipmentProvider provider) {
    final courier = shipment.assignedCourier;
    if (courier != null && courier.name.isNotEmpty && courier.name != 'Unknown') {
      return courier.name;
    }

    final fromList = provider.getCourierById(shipment.assignedCourierId);
    if (fromList != null && fromList.name.isNotEmpty) {
      return fromList.name;
    }

    return 'Unassigned';
  }

  String _courierPhone(ShipmentModel shipment, HubShipmentProvider provider) {
    final assignedPhone = shipment.assignedCourier?.phone?.trim();
    if (assignedPhone != null && assignedPhone.isNotEmpty) {
      return assignedPhone;
    }

    final fromList = provider.getCourierById(shipment.assignedCourierId);
    final listPhone = fromList?.phone?.trim();
    if (listPhone != null && listPhone.isNotEmpty) {
      return listPhone;
    }

    return '—';
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HubShipmentProvider>();
    final shipment = provider.getShipmentById(widget.trackingId);

    if (provider.isLoading && shipment == null) {
      return const KhdoumPage(
        children: [
          KhdoumTopBar(current: HubSection.shipments),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 80),
            child: Center(child: CircularProgressIndicator(color: kSacredOrange)),
          ),
        ],
      );
    }

    if (shipment == null) {
      final errorMessage = provider.errorMessage;
      return KhdoumPage(
        children: [
          const KhdoumTopBar(current: HubSection.shipments),
          _DetailHeading(trackingId: widget.trackingId, subtitle: null, initial: '?'),
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
              child: Column(
                children: [
                  Text(
                    errorMessage ?? 'Shipment not found',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.strong(fontSize: 19, color: errorMessage != null ? kDanger : kDeepNavy),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      if (errorMessage != null)
                        KButton(label: 'Retry', onTap: () => provider.fetchShipmentDetail(widget.trackingId)),
                      KButton(label: 'Back to list', tone: KButtonTone.navy, onTap: () => context.goNamed('shipments')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width < KBreakpoints.phone;
    final statusLabel = _statusLabel(shipment);
    final showOnwardLabel = _isShipmentDeliveredForOnward(shipment);
    final courierName = _courierName(shipment, provider);
    final courierPhone = _courierPhone(shipment, provider);
    final recipientPhone = _orDash(shipment.recipientPhone);
    final sellerName = _orDash(shipment.sellerName);
    final sellerBusiness = shipment.sellerBusinessName ?? shipment.seller?.businessName;
    final sellerPhone = _orDash(shipment.sellerPhone ?? shipment.seller?.phone);

    final detailsCard = SectionCard(
      tone: CardTone.orange,
      title: 'Shipment details',
      icon: (c) => BrandIcon(AppAssets.shipments, color: c),
      child: KeyValueList(
        tone: CardTone.orange,
        rows: [
          ('Courier name', courierName, courierName == 'Unassigned'),
          ('Courier phone', courierPhone, courierPhone == '—'),
          ('Recipient name', _orDash(shipment.recipientName), false),
          ('Recipient phone', recipientPhone, recipientPhone == '—'),
          ('Seller name', sellerName, false),
          if (sellerBusiness != null && sellerBusiness.trim().isNotEmpty) ('Seller business', sellerBusiness.trim(), false),
          ('Seller phone', sellerPhone, sellerPhone == '—'),
          ('Route', _routeSummary(shipment), false),
        ],
      ),
    );

    final pickupCard = SectionCard(
      tone: CardTone.white,
      title: 'Pick up details',
      icon: (c) => Icon(Icons.location_on_rounded, color: c, size: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldGrid(
            children: [
              KField(label: 'Pick up governorate', tone: CardTone.white, value: shipment.pickupGovernorate),
              KField(label: 'Pick up date & time', tone: CardTone.white, value: _formatDateTime(shipment.pickupScheduledAt)),
            ],
          ),
          const SizedBox(height: 14),
          KField(
            label: 'Address',
            tone: CardTone.white,
            value: shipment.pickupLocation?.address,
            trailing: FieldChip(label: 'Map', tone: CardTone.white, onTap: _scrollToMap),
          ),
        ],
      ),
    );

    final dropOffCard = SectionCard(
      tone: CardTone.navy,
      title: 'Drop off details',
      icon: (c) => Icon(Icons.flag_rounded, color: c, size: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldGrid(
            children: [
              KField(label: 'Drop off governorate', tone: CardTone.navy, value: shipment.dropOffGovernorate),
              KField(label: 'Drop off date & time', tone: CardTone.navy, value: _formatDateTime(shipment.dropOffScheduledAt)),
            ],
          ),
          const SizedBox(height: 14),
          KField(
            label: 'Address',
            tone: CardTone.navy,
            value: shipment.dropOffLocation?.address ?? shipment.destination,
            trailing: FieldChip(label: 'Map', tone: CardTone.navy, onTap: _scrollToMap),
          ),
        ],
      ),
    );

    final routeCard = KeyedSubtree(
      key: _routeCardKey,
      child: SectionCard(
        tone: CardTone.white,
        title: 'Route',
        subtitle: '${_orDash(shipment.pickupGovernorate)} → ${_orDash(shipment.dropOffGovernorate)}',
        icon: (c) => BrandIcon(AppAssets.routes, color: c),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: AspectRatio(
                aspectRatio: isPhone ? 4 / 3 : 5 / 3,
                child: ColoredBox(
                  color: const Color(0xffF4F0E7),
                  child: ShipmentDetailMapPanel(
                    shipment: shipment,
                    blockMapGestures: _blockMapGestures,
                    allowMapScrollGestures: !isPhone,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const MapLegend(flat: true),
          ],
        ),
      ),
    );

    final trackerCard = _TrackerCard(statuses: shipment.trackingStatuses);

    // Slightly wider, uniform buttons; content stays centered inside each pill.
    Widget actionButton(Widget child) => ConstrainedBox(constraints: const BoxConstraints(minWidth: 230), child: child);

    // Sits directly under the Drop-off card (inside the left column), centered,
    // so it never moves when the tracker on the right grows taller.
    final actions = Wrap(
      alignment: WrapAlignment.center,
      runAlignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // if (showOnwardLabel) const KTag('Onward courier assign', tone: TagTone.peach),
        actionButton(
          KButton(
            label: 'Assign courier',
            tone: KButtonTone.navy,
            icon: (c) => BrandIcon(AppAssets.couriers, color: c),
            isLoading: _isSubmitting && _submittingAction == _InlineAction.assignCourier,
            onTap: () => _openCourierMenu(provider),
          ),
        ),
        actionButton(
          KButton(
            label: 'Update status',
            icon: (c) => Icon(Icons.timeline_rounded, color: c, size: 20),
            isLoading: _isSubmitting && _submittingAction == _InlineAction.updateStatus,
            onTap: _isSubmitting ? null : () => _openStatusMenu(provider),
          ),
        ),
        if (shipment.trackingId.isNotEmpty)
          actionButton(
            KButton(
              label: 'Print barcode',
              tone: KButtonTone.white,
              icon: (c) => Icon(Icons.print_rounded, color: c, size: 20),
              onTap: () => printBarcodeLabel(context, shipment.trackingId),
            ),
          ),
      ],
    );

    return KhdoumPage(
      children: [
        const KhdoumTopBar(current: HubSection.shipments),
        _DetailHeading(
          trackingId: shipment.trackingId,
          initial: shipment.recipientName,
          subtitle: [
            if (shipment.recipientName.trim().isNotEmpty) 'Recipient · ${shipment.recipientName.trim()}',
            if (recipientPhone != '—') recipientPhone,
          ].join(' · '),
        ),
        Wrap(
          spacing: 20,
          runSpacing: 20,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (shipment.trackingId.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(26, 18, 26, 14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                  child: ShipmentBarcodeDisplay(trackingId: shipment.trackingId),
                ),
              ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusPill(label: statusLabel),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _MiniTile(
                      value: _routeShort(shipment),
                      label: 'Governorate route',
                      background: kSacredOrange,
                      foreground: kDeepNavy,
                    ),
                    _MiniTile(
                      value: _orDash(shipment.pickupGovernorate),
                      label: 'From',
                      background: kDeepNavy,
                      foreground: kCream,
                    ),
                    _MiniTile(
                      value: _orDash(shipment.dropOffGovernorate),
                      label: 'To',
                      background: Colors.white,
                      foreground: kDeepNavy,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final left = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...spaced([detailsCard, pickupCard, dropOffCard], 22),
                const SizedBox(height: 28),
                actions,
              ],
            );
            final right = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([routeCard, trackerCard], 22));
            if (constraints.maxWidth >= KBreakpoints.tablet - 40) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 115, child: left),
                  const SizedBox(width: 24),
                  Expanded(flex: 100, child: right),
                ],
              );
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, const SizedBox(height: 22), right]);
          },
        ),
      ],
    );
  }

  void _scrollToMap() {
    final target = _routeCardKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic, alignment: 0.2);
  }
}

// -----------------------------------------------------------------------------
// Pieces
// -----------------------------------------------------------------------------

class _DetailHeading extends StatelessWidget {
  const _DetailHeading({required this.trackingId, required this.subtitle, required this.initial});

  final String trackingId;
  final String? subtitle;
  final String initial;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = width < KBreakpoints.phone
        ? 32.0
        : width < KBreakpoints.tablet
        ? 42.0
        : 50.0;
    final (prefix, rest) = _splitTrackingId(trackingId);

    return Wrap(
      spacing: 18,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        BackSquareButton(tooltip: 'Back to shipments', onTap: () => context.goNamed('shipments')),
        InitialAvatar(text: initial, size: 64),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width - 180 < 200 ? width : width - 180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    if (prefix.isNotEmpty)
                      TextSpan(
                        text: '$prefix ',
                        style: const TextStyle(color: kSacredOrange),
                      ),
                    TextSpan(text: rest),
                  ],
                ),
                style: AppTextStyles.heading(fontSize: size),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(subtitle!, style: AppTextStyles.body(fontSize: 15, color: kMuted)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniTile extends StatelessWidget {
  const _MiniTile({required this.value, required this.label, required this.background, required this.foreground});

  final String value;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 118),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(18)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTextStyles.heading(fontSize: 24, color: foreground)),
          const SizedBox(height: 4),
          Text(label.toUpperCase(), style: AppTextStyles.eyebrow(fontSize: 11, color: foreground)),
        ],
      ),
    );
  }
}

class _TrackerCard extends StatelessWidget {
  const _TrackerCard({required this.statuses});

  final List<StatusHistoryEntry> statuses;

  List<StatusHistoryEntry> _chronologicalStatuses() {
    final unique = <StatusHistoryEntry>[];
    final indexById = <String, int>{};

    for (final entry in statuses) {
      var title = entry.status.trim();
      if (title.isEmpty) continue;
      if (RegExp(r'due to:\s*$', caseSensitive: false).hasMatch(title)) {
        final reason = (entry.note ?? '').trim();
        if (reason.isNotEmpty) {
          title = '$title$reason';
        }
      }
      final id = title.toLowerCase();
      final resolved = StatusHistoryEntry(status: title, timestamp: entry.timestamp, note: entry.note, location: entry.location);
      final existingIdx = indexById[id];
      if (existingIdx == null) {
        indexById[id] = unique.length;
        unique.add(resolved);
      } else {
        final existing = unique[existingIdx];
        unique[existingIdx] = StatusHistoryEntry(
          status: resolved.status.length >= existing.status.length ? resolved.status : existing.status,
          timestamp: existing.timestamp,
          note: existing.note ?? resolved.note,
          location: existing.location ?? resolved.location,
        );
      }
    }

    unique.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return unique;
  }

  @override
  Widget build(BuildContext context) {
    final timeline = _chronologicalStatuses();

    return SectionCard(
      tone: CardTone.white,
      title: 'Tracker',
      subtitle: '${timeline.length} update${timeline.length == 1 ? '' : 's'}',
      icon: (c) => BrandIcon(AppAssets.calendarClock, color: c),
      child: timeline.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No tracking statuses yet',
                textAlign: TextAlign.center,
                style: AppTextStyles.body(fontSize: 17, color: kMuted),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < timeline.length; i++) _TimelineItem(entry: timeline[i], isLast: i == timeline.length - 1),
              ],
            ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final StatusHistoryEntry entry;
  final bool isLast;

  const _TimelineItem({required this.entry, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final label = trackingStatusDisplayLabel(entry.status);
    final title = label.isEmpty ? entry.status : label;
    final location = (entry.location ?? '').trim();

    return Stack(
      children: [
        if (!isLast)
          const Positioned(
            left: 10,
            top: 24,
            bottom: 0,
            child: SizedBox(width: 2, child: ColoredBox(color: Color(0xffE5DFD3))),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 22,
                height: 22,
                margin: const EdgeInsets.only(top: 1),
                decoration: isLast
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: kPeach, spreadRadius: 4)],
                      )
                    : null,
                child: SvgPicture.asset(
                  AppAssets.timelineCompleted,
                  width: 22,
                  height: 22,
                  colorFilter: brandRecolor(isLast ? kSacredOrange : kSuccess),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.strong(fontSize: 17)),
                    const SizedBox(height: 2),
                    Text(
                      _formatTimelineDate(entry.timestamp),
                      style: AppTextStyles.label(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ).copyWith(color: kMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(color: kDeepNavy, borderRadius: BorderRadius.circular(8)),
                        child: Text(location, style: AppTextStyles.eyebrow(fontSize: 12, color: kCream)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Helpers
// -----------------------------------------------------------------------------

String _orDash(String? value) {
  final v = (value ?? '').trim();
  return v.isEmpty ? '—' : v;
}

/// "KHD-SHP-MUZPQ..." → ("KHD-SHP-", "MUZPQ...").
(String, String) _splitTrackingId(String id) {
  final parts = id.split('-');
  if (parts.length >= 3) {
    return ('${parts[0]}-${parts[1]}-', parts.sublist(2).join('-'));
  }
  if (parts.length == 2) {
    return ('${parts[0]}-', parts[1]);
  }
  return ('', id);
}

String _routeTypeLabel(String? routeType) {
  final raw = (routeType ?? '').trim();
  if (raw.isEmpty) return '';
  final words = raw.replaceAll(RegExp(r'[_\-]+'), ' ').toLowerCase();
  return words[0].toUpperCase() + words.substring(1);
}

String _routeShort(ShipmentModel shipment) {
  final type = (shipment.routeType ?? '').toLowerCase();
  if (type.contains('inter')) return 'Inter';
  if (type.contains('same')) return 'Same';
  final from = (shipment.pickupGovernorate ?? '').trim().toLowerCase();
  final to = (shipment.dropOffGovernorate ?? '').trim().toLowerCase();
  if (from.isEmpty || to.isEmpty) return '—';
  return from == to ? 'Same' : 'Inter';
}

String _routeSummary(ShipmentModel shipment) {
  final countries = [(shipment.departureCountry ?? '').trim(), (shipment.arrivalCountry ?? '').trim()];
  final type = _routeTypeLabel(shipment.routeType);
  final countryPart = countries.every((c) => c.isEmpty) ? '' : '${_orDash(countries[0])} → ${_orDash(countries[1])}';
  final parts = [countryPart, type].where((p) => p.isNotEmpty).toList();
  return parts.isEmpty ? '—' : parts.join(' · ');
}

String _formatDateTime(DateTime? dateTime) {
  if (dateTime == null) return '—';
  return _formatTimelineDate(dateTime);
}

String _formatTimelineDate(DateTime dateTime) {
  final local = dateTime.toLocal();
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')} · ${hour12.toString().padLeft(2, '0')}:$minute $period';
}
