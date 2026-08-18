import 'map_marker_icon_urls.dart';
import 'openstreetmap_init_script.dart';
import '../models/shipment_model.dart';

/// Full HTML document for desktop WebView embeds.
Future<String> buildShipmentsEmbeddedMapHtml(
  List<ShipmentModel> shipments, {
  MapMarkerIconUrls? iconUrls,
  String? readyToken,
  int initGeneration = 0,
  bool embeddedInIframe = false,
  double? initialLatitude,
  double? initialLongitude,
  double? initialZoom,
}) async {
  const containerId = 'map';
  final resolvedIconUrls = iconUrls ?? await resolveMapMarkerIconUrls();
  final initScript = buildOpenStreetMapInitScript(
    containerId: containerId,
    shipments: shipments,
    pickupIconUrl: resolvedIconUrls.pickup,
    dropOffIconUrl: resolvedIconUrls.dropOff,
    readyToken:
        readyToken ??
        shipments.map((shipment) => shipment.trackingId).join(','),
    initGeneration: initGeneration,
    embeddedInIframe: embeddedInIframe,
    initialLatitude: initialLatitude,
    initialLongitude: initialLongitude,
    initialZoom: initialZoom,
  );

  return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <link
    rel="stylesheet"
    href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"
    integrity="sha256-p4NxAoJBhIIN+hmNHrzRCf9tD/miZyoHS5obTRR9BMY="
    crossorigin=""
  />
  <style>
    html, body, #map { height: 100%; margin: 0; padding: 0; }
  </style>
  <script
    src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"
    integrity="sha256-20nQCchB9co0qIjJZRGuk2/Z9VM+kNiyxNV1lvTlZBo="
    crossorigin=""
  ></script>
</head>
<body>
  <div id="$containerId"></div>
  <script>$initScript</script>
</body>
</html>
''';
}
