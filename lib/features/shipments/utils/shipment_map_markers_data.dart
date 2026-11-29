import '../models/shipment_model.dart';

/// Marker payload consumed by the embedded Google Maps JavaScript layer.
List<Map<String, dynamic>> buildShipmentMapMarkersData(List<ShipmentModel> shipments) {
  final markers = <Map<String, dynamic>>[];

  for (final shipment in shipments) {
    final pickup = shipment.pickupLocation;
    if (pickup != null && pickup.latitude != 0 && pickup.longitude != 0) {
      markers.add(_markerPayload(shipment: shipment, kind: 'pickup', lat: pickup.latitude, lng: pickup.longitude));
    }

    final dropOff = shipment.dropOffLocation;
    if (dropOff != null && dropOff.latitude != 0 && dropOff.longitude != 0) {
      markers.add(_markerPayload(shipment: shipment, kind: 'dropoff', lat: dropOff.latitude, lng: dropOff.longitude));
    }
  }

  return markers;
}

String shipmentMarkerWindowTitle(ShipmentModel shipment, String kind) {
  return _hoverInfo(shipment, kind)['title'] as String;
}

String shipmentMarkerWindowSnippet(ShipmentModel shipment, String kind) {
  final info = _hoverInfo(shipment, kind);
  final lines = <String>[
    'Tracking ID: ${info['trackingId']}',
    'Tracking status: ${info['trackingStatus']}',
    'Route type: ${info['routeType']}',
  ];
  final hubDirection = info['hubDirection'] as String;
  if (hubDirection.isNotEmpty) {
    lines.add(hubDirection);
  }
  return lines.join('\n');
}

Map<String, dynamic> _markerPayload({
  required ShipmentModel shipment,
  required String kind,
  required double lat,
  required double lng,
}) {
  return {'lat': lat, 'lng': lng, 'kind': kind, ..._hoverInfo(shipment, kind)};
}

Map<String, dynamic> _hoverInfo(ShipmentModel shipment, String kind) {
  final isPickup = kind == 'pickup';
  final isSameGovernorate = _isSameGovernorate(shipment);
  final routeType = isSameGovernorate ? 'Same Governorate' : 'Inter Governorate';
  final trackingId = shipment.trackingId.trim().isEmpty ? '—' : shipment.trackingId.trim();
  final trackingStatus = shipment.status.trim().isEmpty ? 'Unknown' : shipment.status.trim();

  return {
    'title': isPickup ? 'Pickup' : 'Drop-off',
    'trackingId': trackingId,
    'trackingStatus': trackingStatus,
    'routeType': routeType,
  };
}

bool _isSameGovernorate(ShipmentModel shipment) {
  final pickup = (shipment.pickupGovernorateId ?? shipment.pickupLocation?.governorateId)?.trim();
  final dropOff = (shipment.dropOffGovernorateId ?? shipment.dropOffLocation?.governorateId)?.trim();
  if (pickup != null && pickup.isNotEmpty && dropOff != null && dropOff.isNotEmpty) {
    return pickup.toLowerCase() == dropOff.toLowerCase();
  }

  final type = shipment.routeType?.trim().toLowerCase();
  return type == 'same_governorate';
}
