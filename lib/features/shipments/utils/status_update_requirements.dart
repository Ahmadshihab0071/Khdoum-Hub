import '../models/shipment_status_option.dart';

/// Extra input the backend requires for a status update
/// ("Missing action requirements: ..."). Mirrors the Courier app.
enum StatusRequirement { none, shelfId, pickupDelay, dropOffDelay, pickupAddress, dropOffAddress }

StatusRequirement statusRequirementFor(ShipmentStatusOption option) {
  final label = option.label.trim().toLowerCase();
  final key = option.statusKey.trim().toLowerCase();
  final text = '$label $key';

  if (label == 'shipment received at hub' || label == 'shipment picked up from hub') {
    return StatusRequirement.shelfId;
  }

  final isPickup = text.contains('pick');

  if (text.contains('address')) {
    return isPickup ? StatusRequirement.pickupAddress : StatusRequirement.dropOffAddress;
  }

  if (text.contains('delay') || text.contains('early')) {
    return isPickup ? StatusRequirement.pickupDelay : StatusRequirement.dropOffDelay;
  }

  return StatusRequirement.none;
}

bool isReturnStatus(ShipmentStatusOption option) =>
    '${option.label} ${option.statusKey}'.toLowerCase().contains('return');

/// Delay durations offered by the Courier app (minutes).
const List<int> delayOptionsMinutes = [10, 15, 20, 30, 45, 60];

/// Preset reasons from the Courier app's delay pickup screen.
const List<String> delayPickupReasons = [
  'Traffic on the road',
  'Vehicle problem',
  'Seller asked to reschedule',
  'Behind schedule from last stop',
  'Bad weather',
];

/// Preset reasons from the Courier app's delay drop-off screen.
const List<String> delayDropOffReasons = [
  'Traffic on the road',
  'Vehicle problem',
  'Recipient asked to reschedule',
  'Recipient not answering',
  'Bad weather',
];

/// Preset reasons from the Courier app's delay return screen.
const List<String> delayReturnReasons = [
  'Traffic on the road',
  'Vehicle problem',
  "Seller can't receive it now",
  'Bad weather',
];

List<String> delayReasonsFor(ShipmentStatusOption option) {
  if (isReturnStatus(option)) return delayReturnReasons;
  if (statusRequirementFor(option) == StatusRequirement.pickupDelay) return delayPickupReasons;
  return delayDropOffReasons;
}

/// `variables` for a delay: now + [minutes], formatted as the Courier app
/// sends it (date `yyyy-MM-dd`, time `h:mm a`). Pickup delays use
/// `pickupDate`/`pickupTime`; drop-off and return delays use
/// `dropOffDate`/`dropOffTime`.
Map<String, dynamic> delayVariables(int minutes, {required bool pickup}) {
  final now = DateTime.now();
  final delayed = DateTime(now.year, now.month, now.day, now.hour, now.minute)
      .add(Duration(minutes: minutes));
  String two(int v) => v.toString().padLeft(2, '0');
  final hour12 = delayed.hour % 12 == 0 ? 12 : delayed.hour % 12;
  final period = delayed.hour < 12 ? 'AM' : 'PM';
  final date = '${delayed.year}-${two(delayed.month)}-${two(delayed.day)}';
  final time = '$hour12:${two(delayed.minute)} $period';
  return pickup
      ? {'pickupDate': date, 'pickupTime': time}
      : {'dropOffDate': date, 'dropOffTime': time};
}
