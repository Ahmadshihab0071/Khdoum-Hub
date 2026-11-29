import '../models/shipment_filter.dart';
import '../models/shipment_model.dart';

/// Applies advanced shipment filters client-side.
///
/// TODO: move to server-side filtering once API supports pickupDate,
/// dropOffDate, and assignment status query params.
class ShipmentFilterApplicator {
  ShipmentFilterApplicator._();

  static List<ShipmentModel> apply(
    List<ShipmentModel> shipments,
    ShipmentFilter filter,
  ) {
    if (!filter.hasActiveFilters) {
      return List<ShipmentModel>.from(shipments);
    }

    return shipments.where((shipment) {
      return _matchesPickupDate(shipment, filter) &&
          _matchesDropoffDate(shipment, filter) &&
          // Commented out until country/governorate filters are re-enabled:
          // _matchesDepartureCountry(shipment, filter) &&
          // _matchesArrivalCountry(shipment, filter) &&
          // _matchesGovernorate(shipment, filter) &&
          _matchesUnassignedOnly(shipment, filter) &&
          _matchesSearchQuery(shipment, filter);
    }).toList();
  }

  static bool _matchesPickupDate(ShipmentModel shipment, ShipmentFilter filter) {
    if (filter.pickupDate == null) return true;

    final scheduled = shipment.pickupScheduledAt;
    if (scheduled == null) return false;

    if (filter.pickupTime == null) {
      return _isSameDay(scheduled, filter.pickupDate!);
    }

    return _isSameDay(scheduled, filter.pickupDate!) &&
        scheduled.hour == filter.pickupTime!.hour &&
        scheduled.minute == filter.pickupTime!.minute;
  }

  static bool _matchesDropoffDate(ShipmentModel shipment, ShipmentFilter filter) {
    if (filter.dropoffDate == null) return true;

    final scheduled = shipment.dropOffScheduledAt;
    if (scheduled == null) return false;

    if (filter.dropoffTime == null) {
      return _isSameDay(scheduled, filter.dropoffDate!);
    }

    return _isSameDay(scheduled, filter.dropoffDate!) &&
        scheduled.hour == filter.dropoffTime!.hour &&
        scheduled.minute == filter.dropoffTime!.minute;
  }

  // ignore: unused_element
  static bool _matchesDepartureCountry(
    ShipmentModel shipment,
    ShipmentFilter filter,
  ) {
    if (filter.departureCountry == null) return true;
    final country = shipment.departureCountry;
    if (country == null || country.isEmpty) return false;
    return country.toLowerCase() == filter.departureCountry!.toLowerCase();
  }

  // ignore: unused_element
  static bool _matchesArrivalCountry(
    ShipmentModel shipment,
    ShipmentFilter filter,
  ) {
    if (filter.arrivalCountry == null) return true;
    final country = shipment.arrivalCountry;
    if (country == null || country.isEmpty) return false;
    return country.toLowerCase() == filter.arrivalCountry!.toLowerCase();
  }

  // ignore: unused_element
  static bool _matchesGovernorate(ShipmentModel shipment, ShipmentFilter filter) {
    if (filter.governorate == null) return true;

    final target = filter.governorate!.toLowerCase();
    final pickup = shipment.pickupGovernorate?.toLowerCase();
    final dropOff = shipment.dropOffGovernorate?.toLowerCase();

    return pickup == target || dropOff == target;
  }

  static bool _matchesUnassignedOnly(
    ShipmentModel shipment,
    ShipmentFilter filter,
  ) {
    if (!filter.unassignedOnly) return true;
    final courierId = shipment.assignedCourierId;
    return courierId == null || courierId.isEmpty;
  }

  static bool _matchesSearchQuery(
    ShipmentModel shipment,
    ShipmentFilter filter,
  ) {
    final query = filter.searchQuery?.trim().toLowerCase() ?? '';
    if (query.isEmpty) return true;

    final trackingId = shipment.trackingId.toLowerCase();
    if (trackingId.contains(query)) return true;

    final name = shipment.recipientName.toLowerCase();
    if (name.contains(query)) return true;

    final phoneDigits = (shipment.recipientPhone ?? '').replaceAll(
      RegExp(r'\D'),
      '',
    );
    final queryDigits = query.replaceAll(RegExp(r'\D'), '');
    if (queryDigits.isNotEmpty && phoneDigits.contains(queryDigits)) {
      return true;
    }

    final phone = (shipment.recipientPhone ?? '').toLowerCase();
    return phone.contains(query);
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }
}
