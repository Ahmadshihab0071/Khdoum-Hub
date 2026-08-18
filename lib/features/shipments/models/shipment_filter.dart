import 'package:flutter/material.dart';

class ShipmentFilter {
  const ShipmentFilter({
    this.pickupDate,
    this.pickupTime,
    this.dropoffDate,
    this.dropoffTime,
    this.departureCountry,
    this.arrivalCountry,
    this.governorate,
    this.unassignedOnly = false,
  });

  final DateTime? pickupDate;
  final TimeOfDay? pickupTime;
  final DateTime? dropoffDate;
  final TimeOfDay? dropoffTime;
  final String? departureCountry;
  final String? arrivalCountry;
  final String? governorate;
  final bool unassignedOnly;

  static const empty = ShipmentFilter();

  bool get hasActiveFilters =>
      pickupDate != null ||
      dropoffDate != null ||
      // Commented out until country/governorate filters are re-enabled:
      // departureCountry != null ||
      // arrivalCountry != null ||
      // governorate != null ||
      unassignedOnly;

  ShipmentFilter copyWith({
    DateTime? pickupDate,
    TimeOfDay? pickupTime,
    bool clearPickupDate = false,
    bool clearPickupTime = false,
    DateTime? dropoffDate,
    TimeOfDay? dropoffTime,
    bool clearDropoffDate = false,
    bool clearDropoffTime = false,
    String? departureCountry,
    bool clearDepartureCountry = false,
    String? arrivalCountry,
    bool clearArrivalCountry = false,
    String? governorate,
    bool clearGovernorate = false,
    bool? unassignedOnly,
  }) {
    return ShipmentFilter(
      pickupDate: clearPickupDate ? null : (pickupDate ?? this.pickupDate),
      pickupTime: clearPickupTime ? null : (pickupTime ?? this.pickupTime),
      dropoffDate: clearDropoffDate ? null : (dropoffDate ?? this.dropoffDate),
      dropoffTime: clearDropoffTime ? null : (dropoffTime ?? this.dropoffTime),
      departureCountry: clearDepartureCountry
          ? null
          : (departureCountry ?? this.departureCountry),
      arrivalCountry: clearArrivalCountry
          ? null
          : (arrivalCountry ?? this.arrivalCountry),
      governorate: clearGovernorate ? null : (governorate ?? this.governorate),
      unassignedOnly: unassignedOnly ?? this.unassignedOnly,
    );
  }
}
