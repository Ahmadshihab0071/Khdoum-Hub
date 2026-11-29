/// Turns an API status key (e.g. courier_on_way_to_pickup) into the label shown in the UI.
/// Copied from the Seller app so shipment-detail tracking cards match.
String trackingStatusDisplayLabel(String? status) {
  if (status == null) return '';
  final raw = status.trim();
  if (raw.isEmpty) return '';

  final key = raw
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '')
      .replaceAll(RegExp(r'_+'), '_');

  const labels = <String, String>{
    'shipment_placed': 'Shipment Placed',
    'placed': 'Shipment Placed',
    'courier_assigned': 'Courier Assigned',
    'assigned_to_courier': 'Courier Assigned',
    'onward_courier_assigned': 'Courier Assigned',
    'courier_on_the_way_to_pick_up_shipment': 'The courier is on the way to pick up',
    'courier_on_the_way_to_pick_up_your_shipment': 'The courier is on the way to pick up',
    'courier_on_the_way_to_pickup_shipment': 'The courier is on the way to pick up',
    'courier_on_way_to_pickup': 'The courier is on the way to pick up',
    'courier_on_the_way_to_pick_up': 'The courier is on the way to pick up',
    'courier_on_the_way': 'The courier is on the way to pick up',
    'courier_arrived_to_pick_up_location': 'Courier Arrived to pick-up',
    'courier_arrived_at_pick_up_location': 'Courier Arrived to pick-up',
    'courier_arrived_to_pickup_location': 'Courier Arrived to pick-up',
    'courier_arrived_at_pickup_location': 'Courier Arrived to pick-up',
    'shipment_picked_up': 'Shipment picked-up',
    'shipment_picked': 'Shipment picked-up',
    'courier_on_the_way_to_hub': 'Courier on the way to hub',
    'courier_on_way_to_hub': 'Courier on the way to hub',
    'courier_arrived_at_hub': 'Courier arrived at hub',
    'delivered_to_hub': 'Delivered to hub',
    'courier_on_the_way_to_drop_off_shipment': 'Courier on the way to drop off shipment',
    'courier_on_way_to_dropoff': 'Courier on the way to drop off shipment',
    'courier_arrived_to_drop_off_location': 'Courier arrived at drop off shipment',
    'shipment_settlement_completed': 'Shipment settlement completed',
    'shipment_documented': 'Shipment documented',
    'shipment_delivered': 'Shipment delivered',
    'shipment_returned': 'Shipment returned',
    'shipment_in_return': 'Shipment in return',
    'recipient_not_available': 'Recipient not available',
  };

  if (labels.containsKey(key)) return labels[key]!;

  if (raw.contains('_') && !raw.contains(' ')) {
    final words = key.split('_').where((w) => w.isNotEmpty);
    return words.map((w) => '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
  }
  return raw;
}
