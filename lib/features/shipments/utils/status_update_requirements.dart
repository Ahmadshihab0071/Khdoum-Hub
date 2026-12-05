import '../models/shipment_status_option.dart';

/// Extra input the backend requires for a status update
/// ("Missing action requirements: ..."). Mirrors the Courier app.
enum StatusRequirement { none, shelfId, pickupDelay, dropOffDelay, pickupAddress, dropOffAddress, returnReason }

StatusRequirement statusRequirementFor(ShipmentStatusOption option) {
  final label = option.label.trim().toLowerCase();
  final key = option.statusKey.trim().toLowerCase();
  final text = '$label $key';

  if (label == 'shipment received at hub' || label == 'shipment picked up from hub') {
    return StatusRequirement.shelfId;
  }

  if (isReturnHubShelfStatus(option)) {
    return StatusRequirement.shelfId;
  }

  final isPickup = text.contains('pick');

  if (text.contains('address')) {
    return isPickup ? StatusRequirement.pickupAddress : StatusRequirement.dropOffAddress;
  }

  if (text.contains('delay') || text.contains('early')) {
    return isPickup ? StatusRequirement.pickupDelay : StatusRequirement.dropOffDelay;
  }

  if (isReturnInitiationStatus(option)) {
    return StatusRequirement.returnReason;
  }

  return StatusRequirement.none;
}

/// `key label` as one snake_case string, e.g. "Shipment returned by (Courier)"
/// → "shipment_returned_by_courier".
String _snakeText(ShipmentStatusOption option) =>
    '${option.statusKey} ${option.label}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

/// Return-flow hub statuses that need a shelf ID, same tokens as the Courier
/// app's shelf scan (return received/stored at hub, return collected from hub,
/// failed COD stored at hub).
bool isReturnHubShelfStatus(ShipmentStatusOption option) {
  final s = _snakeText(option);
  if (s.contains('delay')) return false;
  final isReturnFlow = s.contains('return') || s.contains('failed_cod');
  if (!isReturnFlow) return false;
  const hubTokens = ['received_at_hub', 'stored_at_hub', 'handed_to_hub', 'picked_up_from_hub', 'collected_from_hub'];
  return hubTokens.any(s.contains);
}

/// Statuses produced by the apps' "Return Shipment" action
/// (`shipment_returned_by_*`, `shipment_in_return_by_*`, `return_by_*`).
/// They need a return reason, sent as the top-level `reason`.
bool isReturnInitiationStatus(ShipmentStatusOption option) {
  final s = _snakeText(option);
  if (s.contains('delay')) return false;
  return s.contains('returned_by') ||
      s.contains('in_return_by') ||
      s.contains('return_by_') ||
      s.contains('initiate_return') ||
      s.contains('delivery_failed_cod_not_collected_return');
}

/// Courier app: return before reaching the recipient.
const List<String> returnBeforeRecipientReasons = [
  'Package is damaged',
  'Area is unsafe',
  'No entry permission',
  'Weather blocking access',
];

/// Courier app: return at the recipient's door.
const List<String> returnAtDoorReasons = [
  'Recipient refused package',
  "Recipient can't pay (COD)",
  "Cash amount doesn't match",
  'Wrong recipient at address',
  'Recipient not answering',
];

/// Seller app: return requested by the sender.
const List<String> sellerReturnReasons = [
  'Package Refusal by Recipient',
  'Damaged Package',
  'Unsafe Area',
  'Recipient Unable to Pay',
  'Force Majeure',
];

/// Reasons for a return status, picked the same way as the apps:
/// sender/seller returns use the Seller list ("Wrong item sent" only after
/// "Recipient not available"); courier returns use the at-door list after
/// "Recipient not available" / arrival at drop-off, otherwise the
/// before-recipient list.
List<String> returnReasonsFor(ShipmentStatusOption option, String? currentStatusLabel) {
  final s = _snakeText(option);
  final current = (currentStatusLabel ?? '').toLowerCase().replaceAll(' (return)', '').trim();
  final recipientNotAvailable = current.contains('recipient not available');
  if (s.contains('sender') || s.contains('seller')) {
    return [...sellerReturnReasons, if (recipientNotAvailable) 'Wrong item sent'];
  }
  final atDoor = recipientNotAvailable || (current.contains('arrived') && current.contains('drop'));
  return atDoor ? returnAtDoorReasons : returnBeforeRecipientReasons;
}

/// Address-change statuses are sent as the Seller app's actionKey (not statusKey)
/// so the backend saves `variables.address` on the shipment. Null for other statuses.
String? addressChangeActionKey(ShipmentStatusOption option) {
  switch (statusRequirementFor(option)) {
    case StatusRequirement.pickupAddress:
      return 'change_pick_up_address';
    case StatusRequirement.dropOffAddress:
      return 'change_dropoff_address';
    default:
      return null;
  }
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
