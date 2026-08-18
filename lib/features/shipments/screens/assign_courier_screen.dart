import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text.dart';
import '../../../core/widgets/responsive.dart';
import '../models/courier_model.dart';
import '../providers/hub_shipment_provider.dart';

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

  Future<void> _confirmAssignment() async {
    if (_selectedCourierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a courier')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    await context.read<HubShipmentProvider>().confirmAssignCourier(
          trackingId: widget.trackingId,
          courierId: _selectedCourierId!,
        );

    if (!mounted) return;

    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Courier assigned')),
    );
    context.goNamed(
      'shipment-detail',
      pathParameters: {'trackingId': widget.trackingId},
    );
  }

  String _courierLabel(CourierModel courier) {
    final phone = courier.phone;
    if (phone != null && phone.isNotEmpty) {
      return '${courier.name} — $phone';
    }
    if (courier.vehicleType.isNotEmpty) {
      return '${courier.name} — ${courier.vehicleType}';
    }
    return courier.name;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HubShipmentProvider>();
    final couriers = provider.couriers;
    final selectedStillVisible = couriers.any(
      (courier) => courier.userId == _selectedCourierId,
    );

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
          text: 'Assign Courier',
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
                        text: 'Select Courier',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _searchController,
                        enabled: !_isSubmitting,
                        onChanged: provider.updateCourierSearch,
                        decoration: InputDecoration(
                          hintText: 'Search couriers',
                          prefixIcon: const Icon(Icons.search),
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
                      ),
                      const SizedBox(height: 16),
                      if (provider.courierErrorMessage != null) ...[
                        CustomText(
                          text: provider.courierErrorMessage!,
                          color: Colors.red,
                          fontSize: 14,
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => provider.fetchCouriers(
                                      search: provider.courierSearchQuery
                                              .trim()
                                              .isEmpty
                                          ? null
                                          : provider.courierSearchQuery.trim(),
                                    ),
                            child: const Text('Retry'),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (provider.isCourierLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (couriers.isEmpty)
                        const CustomText(
                          text: 'No couriers found',
                          fontSize: 14,
                          color: kTextDark,
                        )
                      else
                        DropdownButtonFormField<String>(
                          value: selectedStillVisible
                              ? _selectedCourierId
                              : null,
                          decoration: InputDecoration(
                            hintText: 'Choose a courier',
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
                          items: couriers
                              .map(
                                (CourierModel courier) =>
                                    DropdownMenuItem<String>(
                                  value: courier.userId,
                                  child: Text(_courierLabel(courier)),
                                ),
                              )
                              .toList(),
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  setState(() => _selectedCourierId = value);
                                  if (value == null) return;
                                  final selected = couriers.firstWhere(
                                    (c) => c.userId == value,
                                  );
                                  debugPrint(
                                    'Selected courier (userId for assign):\n'
                                    '${const JsonEncoder.withIndent('  ').convert(selected.toJson())}',
                                  );
                                },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  height: 56,
                  title: 'Confirm Assignment',
                  titleSize: 16,
                  isLoading: _isSubmitting,
                  onTap: _confirmAssignment,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
