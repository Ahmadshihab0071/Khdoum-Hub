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
    this.returnedOnly = false,
    this.placedOnly = false,
    this.deliveredOnly = false,
    this.searchQuery,
  });

  final DateTime? pickupDate;
  final TimeOfDay? pickupTime;
  final DateTime? dropoffDate;
  final TimeOfDay? dropoffTime;
  final String? departureCountry;
  final String? arrivalCountry;
  final String? governorate;
  final bool unassignedOnly;

  /// Only shipments that are returned or in the process of being returned.
  final bool returnedOnly;

  /// "Unassigned Shipments" button: only shipments whose current status is
  /// "Shipment Placed" (no courier assigned yet).
  final bool placedOnly;

  /// "Delivered Shipments" button: only delivered shipments (normal delivery
  /// or completed return). When off, delivered shipments are hidden.
  final bool deliveredOnly;
  final String? searchQuery;

  static const empty = ShipmentFilter();

  bool get hasActiveFilters =>
      hasActiveAdvancedFilters ||
      returnedOnly ||
      placedOnly ||
      deliveredOnly ||
      (searchQuery != null && searchQuery!.trim().isNotEmpty);

  bool get hasActiveAdvancedFilters =>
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
    bool? returnedOnly,
    bool? placedOnly,
    bool? deliveredOnly,
    String? searchQuery,
    bool clearSearchQuery = false,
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
      returnedOnly: returnedOnly ?? this.returnedOnly,
      placedOnly: placedOnly ?? this.placedOnly,
      deliveredOnly: deliveredOnly ?? this.deliveredOnly,
      searchQuery: clearSearchQuery ? null : (searchQuery ?? this.searchQuery),
    );
  }
}
