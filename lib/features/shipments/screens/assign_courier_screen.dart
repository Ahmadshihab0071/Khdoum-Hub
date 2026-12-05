import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/widgets/khdoum_top_bar.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/courier_model.dart';
import '../providers/hub_shipment_provider.dart';
import '../widgets/shipment_picker_dialogs.dart';

class AssignCourierScreen extends StatefulWidget {
  final String trackingId;

  const AssignCourierScreen({
    super.key,
    required this.trackingId,
  });

  @override
  State<AssignCourierScreen> createState() => _AssignCourierScreenState();
}

class _AssignCourierScreenState extends State<AssignCourierScreen> {
  String? _selectedCourierId;
  bool _isSubmitting = false;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HubShipmentProvider>().fetchCouriers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmAssignment({bool allowOutstandingBalance = false}) async {
    if (_selectedCourierId == null) {
      await showWarningAlert(context, text: 'Please select a courier');
      return;
    }

    setState(() => _isSubmitting = true);

    final provider = context.read<HubShipmentProvider>();
    final success = await provider.confirmAssignCourier(
      trackingId: widget.trackingId,
      courierId: _selectedCourierId!,
      allowOutstandingBalance: allowOutstandingBalance,
    );

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (success) {
      await showSuccessAlert(
        context,
        text: 'Courier assigned',
        onConfirm: () {
          context.goNamed(
            'shipment-detail',
            pathParameters: {'trackingId': widget.trackingId},
          );
        },
      );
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
      await _confirmAssignment(allowOutstandingBalance: true);
      return;
    }

    final errorMessage = provider.errorMessage;
    if (errorMessage != null) {
      await showErrorAlert(context, text: errorMessage);
    }
  }

  void _select(List<CourierModel> couriers, String userId) {
    setState(() => _selectedCourierId = userId);
    final selected = couriers.firstWhere((c) => c.userId == userId);
    debugPrint(
      'Selected courier (userId for assign):\n'
      '${const JsonEncoder.withIndent('  ').convert(selected.toJson())}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HubShipmentProvider>();
    final couriers = provider.couriers;

    Widget list;
    if (provider.isCourierLoading) {
      list = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: kSacredOrange)),
      );
    } else if (couriers.isEmpty) {
      list = Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'No couriers found',
          textAlign: TextAlign.center,
          style: AppTextStyles.body(fontSize: 18, color: kMuted),
        ),
      );
    } else {
      list = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: spaced(
          [
            for (final courier in couriers)
              OptionRow(
                leading: CourierBadge(name: courier.name),
                title: courier.name,
                subtitle: courierSubtitle(courier),
                selected: courier.userId == _selectedCourierId,
                enabled: !_isSubmitting,
                onTap: () => _select(couriers, courier.userId),
              ),
          ],
          8,
        ),
      );
    }

    return KhdoumPage(
      children: [
        const KhdoumTopBar(current: HubSection.shipments),
        Row(
          children: [
            BackSquareButton(
              tooltip: 'Back to shipment',
              onTap: () => context.goNamed(
                'shipment-detail',
                pathParameters: {'trackingId': widget.trackingId},
              ),
            ),
            const SizedBox(width: 18),
            const Expanded(
              child: PageTitle(title: 'Assign', accent: 'courier'),
            ),
          ],
        ),
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SectionCard(
              tone: CardTone.white,
              title: 'Select courier',
              subtitle: widget.trackingId,
              icon: (c) => BrandIcon(AppAssets.couriers, color: c),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DialogSearchField(
                    controller: _searchController,
                    hint: 'Search couriers',
                    enabled: !_isSubmitting,
                    onChanged: provider.updateCourierSearch,
                  ),
                  const SizedBox(height: 14),
                  if (provider.courierErrorMessage != null) ...[
                    Text(
                      provider.courierErrorMessage!,
                      style: AppTextStyles.strong(fontSize: 16, color: kDanger),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: KButton(
                        label: 'Retry',
                        small: true,
                        tone: KButtonTone.white,
                        onTap: _isSubmitting
                            ? null
                            : () => provider.fetchCouriers(
                                  search: provider.courierSearchQuery.trim().isEmpty
                                      ? null
                                      : provider.courierSearchQuery.trim(),
                                ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  list,
                  const SizedBox(height: 20),
                  KButton(
                    label: 'Confirm assignment',
                    expand: true,
                    isLoading: _isSubmitting,
                    icon: (c) => BrandIcon(AppAssets.checkCircle, color: c),
                    onTap: _confirmAssignment,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
