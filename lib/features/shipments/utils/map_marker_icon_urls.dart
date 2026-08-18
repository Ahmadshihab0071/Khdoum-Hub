import 'dart:convert';

import 'package:flutter/services.dart';

import 'map_marker_assets.dart';

class MapMarkerIconUrls {
  const MapMarkerIconUrls({
    required this.pickup,
    required this.dropOff,
  });

  final String pickup;
  final String dropOff;
}

/// Embeds marker PNGs as data URLs so they load reliably on web and desktop.
Future<MapMarkerIconUrls> resolveMapMarkerIconUrls() async {
  return MapMarkerIconUrls(
    pickup: await _toDataUrl(MapMarkerAssets.pickupPath),
    dropOff: await _toDataUrl(MapMarkerAssets.dropOffPath),
  );
}

Future<String> _toDataUrl(String assetPath) async {
  final bytes = await rootBundle.load(assetPath);
  return 'data:image/png;base64,${base64Encode(bytes.buffer.asUint8List())}';
}
