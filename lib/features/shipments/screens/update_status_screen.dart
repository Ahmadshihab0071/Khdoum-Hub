import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/widgets/khdoum_top_bar.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../providers/hub_shipment_provider.dart';

class UpdateStatusScreen extends StatefulWidget {
  final String trackingId;

  const UpdateStatusScreen({super.key, required this.trackingId});

  @override
  State<UpdateStatusScreen> createState() => _UpdateStatusScreenState();
}

class _UpdateStatusScreenState extends State<UpdateStatusScreen> {
  String? _selectedStatus;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<HubShipmentProvider>();
      if (provider.statusOptions.isEmpty) {
        provider.fetchStatusOptions();
      }
    });
  }

  Future<void> _confirmUpdate() async {
    if (_selectedStatus == null) {
      await showWarningAlert(context, text: 'Please select a status');
      return;
    }

    setState(() => _isSubmitting = true);

    final provider = context.read<HubShipmentProvider>();
    final success = await provider.confirmUpdateStatus(trackingId: widget.trackingId, statusKey: _selectedStatus!);

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (success) {
      await showSuccessAlert(
        context,
        text: 'Status updated',
        onConfirm: () {
          context.goNamed('shipment-detail', pathParameters: {'trackingId': widget.trackingId});
        },
      );
      return;
    }

    final errorMessage = provider.errorMessage;
    if (errorMessage != null) {
      await showErrorAlert(context, text: errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusOptions = context.watch<HubShipmentProvider>().statusOptions;

    return KhdoumPage(
      maxWidth: 1480,
      children: [
        const KhdoumTopBar(current: HubSection.shipments),
        Row(
          children: [
            BackSquareButton(
              tooltip: 'Back to shipment',
              onTap: () => context.goNamed('shipment-detail', pathParameters: {'trackingId': widget.trackingId}),
            ),
            const SizedBox(width: 18),
            const Expanded(
              child: PageTitle(title: 'Update', accent: 'status'),
            ),
          ],
        ),
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SectionCard(
              tone: CardTone.orange,
              title: 'New status',
              subtitle: widget.trackingId,
              icon: (c) => Icon(Icons.timeline_rounded, color: c, size: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (statusOptions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No status options available',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body(fontSize: 18, color: kMuted),
                      ),
                    )
                  else
                    ...spaced([
                      for (final status in statusOptions)
                        OptionRow(
                          title: status.label,
                          selected: _selectedStatus == status.statusKey,
                          enabled: !_isSubmitting,
                          onTap: () => setState(() => _selectedStatus = status.statusKey),
                        ),
                    ], 8),
                  const SizedBox(height: 20),
                  KButton(
                    label: 'Confirm',
                    expand: true,
                    isLoading: _isSubmitting,
                    icon: (c) => BrandIcon(AppAssets.checkCircle, color: c),
                    onTap: _confirmUpdate,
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
