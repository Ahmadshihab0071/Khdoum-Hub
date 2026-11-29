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
    href="https://fonts.googleapis.com/css2?family=Alumni+Sans:wght@400;700&display=swap"
  />
  <link
    rel="stylesheet"
    href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"
    integrity="sha256-p4NxAoJBhIIN+hmNHrzRCf9tD/miZyoHS5obTRR9BMY="
    crossorigin=""
  />
  <style>
    html, body, #map { height: 100%; margin: 0; padding: 0; }
    #khdoum-hover-card {
      display: none;
      position: fixed;
      z-index: 10000;
      pointer-events: none;
      background: #17222B;
      color: #EFEAE0;
      border-radius: 18px;
      padding: 14px 16px;
      min-width: 220px;
      max-width: 300px;
      box-shadow: 0 12px 28px rgba(23,34,43,0.3);
      font-family: 'Alumni Sans', 'Arial Narrow', sans-serif;
      font-size: 15px;
      line-height: 1.35;
    }
    #khdoum-hover-card .khdoum-marker-tooltip-title {
      font-weight: 700;
      font-size: 21px;
      margin-bottom: 6px;
    }
    #khdoum-hover-card .khdoum-marker-tooltip-label {
      color: #F47623;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.08em;
      font-size: 12px;
    }
    .leaflet-container { background: #F4F0E7; font-family: 'Alumni Sans', sans-serif; }
    .leaflet-bar { border: none !important; box-shadow: none !important; }
    .leaflet-bar a, .leaflet-bar a:hover {
      width: 44px !important; height: 44px !important; line-height: 44px !important;
      margin-bottom: 8px; border: none !important; border-radius: 12px !important;
      background: #ffffff; color: #17222B; font-size: 22px;
      box-shadow: 0 3px 10px rgba(23,34,43,0.12);
    }
    .leaflet-top.leaflet-left { top: 6px; left: 6px; }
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
