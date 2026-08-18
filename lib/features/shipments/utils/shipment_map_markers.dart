import 'package:flutter/widgets.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'map_marker_assets.dart';

class ShipmentMapMarkers {
  ShipmentMapMarkers._();

  static BitmapDescriptor? _pickupIcon;
  static BitmapDescriptor? _dropOffIcon;

  static Future<BitmapDescriptor> pickupIcon() async {
    _pickupIcon ??= await BitmapDescriptor.asset(
      const ImageConfiguration(
        devicePixelRatio: 2.5,
        size: Size(MapMarkerAssets.displayWidth, MapMarkerAssets.displayHeight),
      ),
      MapMarkerAssets.pickupPath,
    );
    return _pickupIcon!;
  }

  static Future<BitmapDescriptor> dropOffIcon() async {
    _dropOffIcon ??= await BitmapDescriptor.asset(
      const ImageConfiguration(
        devicePixelRatio: 2.5,
        size: Size(MapMarkerAssets.displayWidth, MapMarkerAssets.displayHeight),
      ),
      MapMarkerAssets.dropOffPath,
    );
    return _dropOffIcon!;
  }
}

LatLngBounds boundsFromPoints(Iterable<LatLng> points) {
  assert(points.isNotEmpty);

  var minLat = points.first.latitude;
  var maxLat = points.first.latitude;
  var minLng = points.first.longitude;
  var maxLng = points.first.longitude;

  for (final point in points) {
    minLat = minLat < point.latitude ? minLat : point.latitude;
    maxLat = maxLat > point.latitude ? maxLat : point.latitude;
    minLng = minLng < point.longitude ? minLng : point.longitude;
    maxLng = maxLng > point.longitude ? maxLng : point.longitude;
  }

  return LatLngBounds(
    southwest: LatLng(minLat, minLng),
    northeast: LatLng(maxLat, maxLng),
  );
}
