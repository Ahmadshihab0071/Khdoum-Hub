/// Pickup and drop-off marker images used on the shipments map.
class MapMarkerAssets {
  MapMarkerAssets._();

  static const String pickupPath = 'assets/images/pickup.png';
  static const String dropOffPath = 'assets/images/dropoff.png';

  static const double pickupWidth = 95;
  static const double pickupHeight = 145;
  static const double dropOffWidth = 96;
  static const double dropOffHeight = 144;

  /// Display size on the map while preserving the pin aspect ratio.
  static const double displayWidth = 38;
  static const double displayHeight = 58;

  /// Bottom-center anchor so the pin tip sits on the coordinate.
  static const double anchorX = 0.5;
  static const double anchorY = 1.0;
}
