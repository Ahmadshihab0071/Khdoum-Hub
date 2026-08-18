import '../models/shipment_model.dart';

/// Marker payload consumed by the embedded Google Maps JavaScript layer.
List<Map<String, dynamic>> buildShipmentMapMarkersData(List<ShipmentModel> shipments) {
  final markers = <Map<String, dynamic>>[];

  for (final shipment in shipments) {
    final pickup = shipment.pickupLocation;
    if (pickup != null && pickup.latitude != 0 && pickup.longitude != 0) {
      markers.add({
        'lat': pickup.latitude,
        'lng': pickup.longitude,
        'title': 'Pickup • ${shipment.trackingId}',
        'snippet': pickup.address ?? shipment.hubName,
        'kind': 'pickup',
        'trackingId': shipment.trackingId,
      });
    }

    final dropOff = shipment.dropOffLocation;
    if (dropOff != null && dropOff.latitude != 0 && dropOff.longitude != 0) {
      markers.add({
        'lat': dropOff.latitude,
        'lng': dropOff.longitude,
        'title': 'Drop-off • ${shipment.trackingId}',
        'snippet': dropOff.address ?? shipment.destination,
        'kind': 'dropoff',
        'trackingId': shipment.trackingId,
      });
    }
  }

  return markers;
}
