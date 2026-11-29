import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/shipment_model.dart';
import '../utils/embedded_map_html_builder.dart';

/// OpenStreetMap embed via WebView (macOS / Windows / Linux desktop).
class ShipmentsEmbeddedMapView extends StatefulWidget {
  const ShipmentsEmbeddedMapView({
    super.key,
    required this.shipments,
    required this.onMarkerTap,
    this.blockPointerEvents = false,
    this.initialLatitude,
    this.initialLongitude,
    this.initialZoom,
    this.onCameraChanged,
  });

  final List<ShipmentModel> shipments;
  final ValueChanged<String> onMarkerTap;
  final bool blockPointerEvents;
  final double? initialLatitude;
  final double? initialLongitude;
  final double? initialZoom;
  final void Function(double latitude, double longitude, double zoom)?
      onCameraChanged;

  @override
  State<ShipmentsEmbeddedMapView> createState() => _ShipmentsEmbeddedMapViewState();
}

class _ShipmentsEmbeddedMapViewState extends State<ShipmentsEmbeddedMapView> {
  late final WebViewController _controller;
  String? _loadedSignature;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'MarkerChannel',
        onMessageReceived: (message) => widget.onMarkerTap(message.message),
      )
      ..addJavaScriptChannel(
        'CameraChannel',
        onMessageReceived: (message) => _handleCameraMessage(message.message),
      );
    _loadMap();
  }

  @override
  void didUpdateWidget(covariant ShipmentsEmbeddedMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final signature = _shipmentSignature(widget.shipments);
    if (signature != _loadedSignature) {
      _loadMap();
    }
  }

  Future<void> _loadMap() async {
    final signature = _shipmentSignature(widget.shipments);
    _loadedSignature = signature;
    final html = await buildShipmentsEmbeddedMapHtml(
      widget.shipments,
      initialLatitude: widget.initialLatitude,
      initialLongitude: widget.initialLongitude,
      initialZoom: widget.initialZoom,
    );
    await _controller.loadHtmlString(
      html,
      baseUrl: 'http://localhost/',
    );
  }

  void _handleCameraMessage(String message) {
    final onCameraChanged = widget.onCameraChanged;
    if (onCameraChanged == null) {
      return;
    }
    final parts = message.split(',');
    if (parts.length != 3) {
      return;
    }
    final latitude = double.tryParse(parts[0]);
    final longitude = double.tryParse(parts[1]);
    final zoom = double.tryParse(parts[2]);
    if (latitude == null || longitude == null || zoom == null) {
      return;
    }
    onCameraChanged(latitude, longitude, zoom);
  }

  String _shipmentSignature(List<ShipmentModel> shipments) {
    return 'hover-v10:${shipments.map((shipment) => shipment.trackingId).join(',')}';
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: widget.blockPointerEvents,
      child: WebViewWidget(controller: _controller),
    );
  }
}
