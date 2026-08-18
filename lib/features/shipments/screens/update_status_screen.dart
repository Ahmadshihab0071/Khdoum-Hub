import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text.dart';
import '../../../core/widgets/responsive.dart';
import '../providers/hub_shipment_provider.dart';

class UpdateStatusScreen extends StatefulWidget {
  final String trackingId;

  const UpdateStatusScreen({
    super.key,
    required this.trackingId,
  });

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a status')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    await context.read<HubShipmentProvider>().confirmUpdateStatus(
          trackingId: widget.trackingId,
          statusKey: _selectedStatus!,
        );

    if (!mounted) return;

    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Status updated')),
    );
    context.goNamed(
      'shipment-detail',
      pathParameters: {'trackingId': widget.trackingId},
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusOptions = context.watch<HubShipmentProvider>().statusOptions;

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: kTextDark),
          onPressed: () => context.goNamed(
            'shipment-detail',
            pathParameters: {'trackingId': widget.trackingId},
          ),
        ),
        title: const CustomText(
          text: 'Update Status',
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: Responsive.pagePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CustomText(
                        text: 'New Status',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedStatus,
                        decoration: InputDecoration(
                          hintText: 'Choose a status',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: const BorderSide(color: kGray),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: const BorderSide(color: kGray),
                          ),
                        ),
                        items: statusOptions
                            .map(
                              (status) => DropdownMenuItem<String>(
                                value: status.statusKey,
                                child: Text(status.label),
                              ),
                            )
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (value) => setState(() => _selectedStatus = value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  height: 56,
                  title: 'Confirm Update',
                  titleSize: 16,
                  isLoading: _isSubmitting,
                  onTap: _confirmUpdate,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
