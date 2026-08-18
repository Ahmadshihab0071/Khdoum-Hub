import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text.dart';
import '../../../core/widgets/responsive.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shipment_model.dart';
import '../models/shipment_status_option.dart';
import '../providers/hub_shipment_provider.dart';
import '../widgets/shipment_barcode_display.dart';
import '../widgets/shipment_detail_map_panel.dart';

class HubShipmentDetailScreen extends StatefulWidget {
  final String trackingId;

  const HubShipmentDetailScreen({super.key, required this.trackingId});

  @override
  State<HubShipmentDetailScreen> createState() =>
      _HubShipmentDetailScreenState();
}

class _HubShipmentDetailScreenState extends State<HubShipmentDetailScreen> {
  bool _blockMapGestures = false;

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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HubShipmentProvider>();
    final shipment = provider.getShipmentById(widget.trackingId);

    if (provider.isLoading && shipment == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: kRed)),
      );
    }

    if (shipment == null) {
      final errorMessage = provider.errorMessage;
      return Scaffold(
        appBar: AppBar(title: const CustomText(text: 'Shipment')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomText(
                text: errorMessage ?? 'Shipment not found',
                fontSize: 14,
                color: errorMessage != null ? kRed : null,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (errorMessage != null)
                TextButton(
                  onPressed: () =>
                      provider.fetchShipmentDetail(widget.trackingId),
                  child: const Text('Retry'),
                ),
              CustomOutlinedButton(
                title: 'Back to list',
                onTap: () => context.goNamed('shipments'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: kTextDark),
          onPressed: () => context.goNamed('shipments'),
        ),
        title: CustomText(
          text: shipment.trackingId,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: Responsive.isDesktop(context)
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SizedBox(
                    height: constraints.maxHeight,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DesktopDetailPanel(
                          trackingId: shipment.trackingId,
                          height: constraints.maxHeight,
                          onPanelOpenChanged: (isOpen) {
                            setState(() => _blockMapGestures = isOpen);
                          },
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              bottomLeft: Radius.circular(16),
                            ),
                            child: ShipmentDetailMapPanel(
                              shipment: shipment,
                              blockMapGestures: _blockMapGestures,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            )
          : ListView(
              padding: Responsive.pagePadding(context),
              children: [
                PointerInterceptor(
                  child: _DetailInfoPanel(
                    trackingId: shipment.trackingId,
                    onPanelOpenChanged: (isOpen) {
                      setState(() => _blockMapGestures = isOpen);
                    },
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.45,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ShipmentDetailMapPanel(
                      shipment: shipment,
                      blockMapGestures: _blockMapGestures,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _DesktopDetailPanel extends StatelessWidget {
  const _DesktopDetailPanel({
    required this.trackingId,
    required this.height,
    required this.onPanelOpenChanged,
  });

  final String trackingId;
  final double height;
  final ValueChanged<bool> onPanelOpenChanged;

  static const double _width = 420;

  @override
  Widget build(BuildContext context) {
    return PointerInterceptor(
      child: SizedBox(
        width: _width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              physics: const AlwaysScrollableScrollPhysics(),
              child: _DetailInfoPanel(
                trackingId: trackingId,
                showOuterCard: false,
                onPanelOpenChanged: onPanelOpenChanged,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailInfoPanel extends StatefulWidget {
  final String trackingId;
  final ValueChanged<bool>? onPanelOpenChanged;
  final bool showOuterCard;

  const _DetailInfoPanel({
    required this.trackingId,
    this.onPanelOpenChanged,
    this.showOuterCard = true,
  });

  @override
  State<_DetailInfoPanel> createState() => _DetailInfoPanelState();
}

enum _InlineAction { updateStatus, assignCourier }

class _DetailInfoPanelState extends State<_DetailInfoPanel> {
  final GlobalKey _updateStatusButtonKey = GlobalKey();
  final GlobalKey _assignCourierButtonKey = GlobalKey();
  bool _isSubmitting = false;
  _InlineAction? _submittingAction;

  void _setPanelOpen(bool isOpen) {
    widget.onPanelOpenChanged?.call(isOpen);
  }

  Future<String?> _showActionMenu({
    required GlobalKey anchorKey,
    required List<PopupMenuEntry<String>> items,
  }) async {
    if (_isSubmitting || items.isEmpty) {
      return null;
    }

    final renderObject = anchorKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return null;
    }

    final overlay = Overlay.of(context).context.findRenderObject();
    if (overlay is! RenderBox) {
      return null;
    }

    final buttonOrigin = renderObject.localToGlobal(Offset.zero, ancestor: overlay);
    final buttonRect = buttonOrigin & renderObject.size;

    _setPanelOpen(true);

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        buttonRect,
        Offset.zero & overlay.size,
      ),
      items: items,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
    );

    if (mounted) {
      _setPanelOpen(false);
    }

    return selected;
  }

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

    final selected = await _showSearchableStatusMenu(
      options: provider.statusOptions,
    );

    if (selected == null) return;

    final selectedOption = provider.statusOptions
        .where((option) => option.statusKey == selected)
        .firstOrNull;

    if (selectedOption != null &&
        _isOnwardCourierAssignStatus(selectedOption)) {
      final courierId = await _pickCourierId(provider);
      if (courierId == null) return;
      await _assignCourier(courierId);
      return;
    }

    await _updateStatus(selected);
  }

  Future<String?> _showSearchableStatusMenu({
    required List<ShipmentStatusOption> options,
  }) async {
    if (_isSubmitting || options.isEmpty) {
      return null;
    }

    _setPanelOpen(true);

    final searchController = TextEditingController();
    try {
      final selected = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final query = searchController.text.trim().toLowerCase();
              final filtered = options.where((status) {
                if (query.isEmpty) return true;
                return status.label.toLowerCase().contains(query);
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
                    borderRadius: BorderRadius.circular(12),
                    elevation: 8,
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: TextField(
                              controller: searchController,
                              autofocus: true,
                              decoration: InputDecoration(
                                hintText: 'Search',
                                prefixIcon:
                                    const Icon(Icons.search, color: kGray),
                                filled: true,
                                fillColor: kBackground,
                                isDense: true,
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
                          const Divider(height: 1, color: kBorder),
                          if (filtered.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'No status options available',
                                textAlign: TextAlign.center,
                              ),
                            )
                          else
                            ...filtered.map(
                              (status) => ListTile(
                                title: Text(
                                  status.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () => Navigator.pop(
                                  dialogContext,
                                  status.statusKey,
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

      return selected;
    } finally {
      searchController.dispose();
      if (mounted) {
        _setPanelOpen(false);
      }
    }
  }

  Future<void> _openCourierMenu(HubShipmentProvider provider) async {
    if (_isSubmitting) return;

    final shipment = provider.getShipmentById(widget.trackingId);
    if (shipment != null && _isCourierAssigned(shipment, provider)) return;

    final selected = await _pickCourierId(provider);
    if (selected != null) {
      await _assignCourier(selected);
    }
  }

  Future<String?> _pickCourierId(HubShipmentProvider provider) async {
    if (provider.couriers.isEmpty) {
      await provider.fetchCouriers();
      if (!mounted) return null;
    }

    if (provider.couriers.isEmpty) {
      _showEmptyOptionsMessage('No couriers available');
      return null;
    }

    return _showActionMenu(
      anchorKey: _assignCourierButtonKey,
      items: provider.couriers
          .map(
            (courier) => PopupMenuItem<String>(
              value: courier.id,
              child: Text(
                '${courier.name} — ${courier.vehicleType}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
    );
  }

  bool _isOnwardCourierAssignStatus(ShipmentStatusOption status) {
    final key = status.statusKey.toLowerCase();
    final label = status.label.toLowerCase();
    if (key.contains('awaiting') || label.contains('awaiting')) {
      return false;
    }
    final combined = '$key $label';
    return combined.contains('onward') &&
        (combined.contains('assign') || combined.contains('courier'));
  }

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

  bool _isCourierAssigned(
    ShipmentModel shipment,
    HubShipmentProvider provider,
  ) {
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _assignCourier(String? courierId) async {
    if (courierId == null || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _submittingAction = _InlineAction.assignCourier;
    });

    final provider = context.read<HubShipmentProvider>();
    final success = await provider.confirmAssignCourier(
      trackingId: widget.trackingId,
      courierId: courierId,
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      _submittingAction = null;
    });

    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Courier assigned')));
      return;
    }

    final errorMessage = provider.errorMessage;
    if (errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }

  Future<void> _updateStatus(String? statusKey) async {
    if (statusKey == null || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _submittingAction = _InlineAction.updateStatus;
    });

    final provider = context.read<HubShipmentProvider>();
    final success = await provider.confirmUpdateStatus(
      trackingId: widget.trackingId,
      statusKey: statusKey,
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      _submittingAction = null;
    });

    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Status updated')));
      return;
    }

    final errorMessage = provider.errorMessage;
    if (errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HubShipmentProvider>();
    final authProvider = context.read<AuthProvider>();
    final shipment = provider.getShipmentById(widget.trackingId);

    if (shipment == null) {
      return const SizedBox.shrink();
    }

    final courierAssigned = _isCourierAssigned(shipment, provider);
    final showOnwardCourierAssignLabel =
        _isShipmentDeliveredForOnward(shipment);

    final actionButtons = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showOnwardCourierAssignLabel) ...[
          const CustomText(
            text: 'Onward Courier Assign',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          const SizedBox(height: 8),
        ],
        KeyedSubtree(
          key: _assignCourierButtonKey,
          child: CustomOutlinedButton(
            title: 'Assign Courier',
            isLoading:
                _isSubmitting &&
                _submittingAction == _InlineAction.assignCourier,
            onTap: courierAssigned ? null : () => _openCourierMenu(provider),
          ),
        ),
        const SizedBox(height: 12),
        KeyedSubtree(
          key: _updateStatusButtonKey,
          child: CustomButton(
            height: 52,
            title: 'Update Status',
            titleSize: 16,
            isLoading:
                _isSubmitting &&
                _submittingAction == _InlineAction.updateStatus,
            onTap: _isSubmitting ? null : () => _openStatusMenu(provider),
          ),
        ),
      ],
    );

    final panelContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InfoRow(label: 'Tracking ID', value: shipment.trackingId),
        if (shipment.trackingId.isNotEmpty) ...[
          Center(
            child: ShipmentBarcodeDisplay(trackingId: shipment.trackingId),
          ),
          const SizedBox(height: 14),
        ],
        _InfoRow(label: 'Status', value: shipment.status),
        _InfoRow(
          label: 'Hub',
          value: _resolveHubName(shipment, authProvider),
        ),
        _InfoRow(label: 'Courier', value: _courierLabel(shipment, provider)),
        _InfoRow(label: 'Recipient', value: shipment.recipientName),
        const SizedBox(height: 24),
        actionButtons,
        const SizedBox(height: 24),
        const Divider(height: 1, color: kBorder),
        const SizedBox(height: 24),
        _TrackingStatusPanel(statuses: shipment.trackingStatuses),
      ],
    );

    if (!widget.showOuterCard) {
      return panelContent;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: panelContent,
    );
  }

  String _resolveHubName(ShipmentModel shipment, AuthProvider authProvider) {
    if (shipment.hubName != 'Unknown hub' && shipment.hubName.isNotEmpty) {
      return shipment.hubName;
    }

    for (final hubAccess in authProvider.hubs) {
      if (hubAccess.hubId == authProvider.selectedHubId) {
        final name = hubAccess.hub.name.trim();
        if (name.isNotEmpty) {
          return name;
        }
      }
    }

    return shipment.hubName;
  }

  String _courierLabel(ShipmentModel shipment, HubShipmentProvider provider) {
    final courier = shipment.assignedCourier;
    if (courier != null &&
        courier.name.isNotEmpty &&
        courier.name != 'Unknown') {
      if (courier.vehicleType != 'Unknown' && courier.vehicleType.isNotEmpty) {
        return '${courier.name} (${courier.vehicleType})';
      }
      return courier.name;
    }

    return provider.courierDisplayName(shipment.assignedCourierId);
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: CustomText(
              text: label,
              fontSize: 14,
              color: kGray,
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: CustomText(
              text: value,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingStatusPanel extends StatelessWidget {
  final List<StatusHistoryEntry> statuses;

  const _TrackingStatusPanel({required this.statuses});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CustomText(
          text: 'Tracking Status',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        const SizedBox(height: 20),
        if (statuses.isEmpty)
          const CustomText(
            text: 'No tracking statuses yet',
            fontSize: 14,
            color: kGray,
          )
        else
          ...List.generate(statuses.length, (index) {
            final entry = statuses[index];
            final isLast = index == statuses.length - 1;

            return _TimelineItem(entry: entry, isLast: isLast);
          }),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final StatusHistoryEntry entry;
  final bool isLast;

  const _TimelineItem({required this.entry, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: kRed,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: kBorder)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.status,
                    style: AppTextStyles.body(
                      fontSize: 14,
                      color: kTextDark,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  CustomText(
                    text: _formatDateTime(entry.timestamp),
                    fontSize: 12,
                    color: kGrayLight,
                  ),
                  if (entry.location != null && entry.location!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    CustomText(
                      text: entry.location!,
                      fontSize: 12,
                      color: kGray,
                    ),
                  ],
                  if (entry.note != null) ...[
                    const SizedBox(height: 4),
                    CustomText(text: entry.note!, fontSize: 12, color: kGray),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} $hour:$minute';
  }
}
