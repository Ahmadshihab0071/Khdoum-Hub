import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../../core/config/maps_config.dart';
import '../../../core/theme/colors.dart';
import '../../../core/utils/maps_platform.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/shipment_model.dart';
import '../utils/map_marker_assets.dart';
import '../utils/shipment_map_markers.dart';
import '../utils/shipment_map_markers_data.dart';
import 'shipments_embedded_map_view.dart';

class ShipmentDetailMapPanel extends StatefulWidget {
  const ShipmentDetailMapPanel({
    super.key,
    required this.shipment,
    this.blockMapGestures = false,
    this.allowMapScrollGestures = true,
  });

  final ShipmentModel shipment;
  final bool blockMapGestures;

  /// When false, vertical drag scrolls the parent page instead of panning the map.
  final bool allowMapScrollGestures;

  @override
  State<ShipmentDetailMapPanel> createState() => _ShipmentDetailMapPanelState();
}

class _ShipmentDetailMapPanelState extends State<ShipmentDetailMapPanel> {
  final Completer<GoogleMapController> _mapController =
      Completer<GoogleMapController>();

  Set<Marker> _markers = {};
  bool _markersReady = false;

  @override
  void initState() {
    super.initState();
    if (useNativeGoogleMap) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _buildMarkers());
    } else {
      _markersReady = true;
    }
  }

  Future<void> _buildMarkers() async {
    final shipment = widget.shipment;
    final pickupIcon = await ShipmentMapMarkers.pickupIcon();
    final dropOffIcon = await ShipmentMapMarkers.dropOffIcon();
    final markers = <Marker>{};

    final pickup = shipment.pickupLocation;
    if (pickup != null && pickup.latitude != 0 && pickup.longitude != 0) {
      markers.add(
        Marker(
          markerId: MarkerId('pickup_${shipment.trackingId}'),
          position: LatLng(pickup.latitude, pickup.longitude),
          icon: pickupIcon,
          anchor: const Offset(
            MapMarkerAssets.anchorX,
            MapMarkerAssets.anchorY,
          ),
          infoWindow: InfoWindow(
            title: shipmentMarkerWindowTitle(shipment, 'pickup'),
            snippet: shipmentMarkerWindowSnippet(shipment, 'pickup'),
          ),
        ),
      );
    }

    final dropOff = shipment.dropOffLocation;
    if (dropOff != null && dropOff.latitude != 0 && dropOff.longitude != 0) {
      markers.add(
        Marker(
          markerId: MarkerId('dropoff_${shipment.trackingId}'),
          position: LatLng(dropOff.latitude, dropOff.longitude),
          icon: dropOffIcon,
          anchor: const Offset(
            MapMarkerAssets.anchorX,
            MapMarkerAssets.anchorY,
          ),
          infoWindow: InfoWindow(
            title: shipmentMarkerWindowTitle(shipment, 'dropoff'),
            snippet: shipmentMarkerWindowSnippet(shipment, 'dropoff'),
          ),
        ),
      );
    }

    if (!mounted) return;

    setState(() {
      _markers = markers;
      _markersReady = true;
    });

    await _fitMapToMarkers(markers);
  }

  Future<void> _fitMapToMarkers(Set<Marker> markers) async {
    if (!_mapController.isCompleted || markers.isEmpty) {
      return;
    }

    final controller = await _mapController.future;
    final bounds = boundsFromPoints(markers.map((marker) => marker.position));
    await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 72));
  }

  LatLng _initialCameraTarget() {
    final pickup = widget.shipment.pickupLocation;
    if (pickup != null && pickup.latitude != 0 && pickup.longitude != 0) {
      return LatLng(pickup.latitude, pickup.longitude);
    }

    final dropOff = widget.shipment.dropOffLocation;
    if (dropOff != null && dropOff.latitude != 0 && dropOff.longitude != 0) {
      return LatLng(dropOff.latitude, dropOff.longitude);
    }

    return const LatLng(
      MapsConfig.defaultLatitude,
      MapsConfig.defaultLongitude,
    );
  }

  Future<void> _zoomBy(double amount) async {
    if (!useNativeGoogleMap || !_mapController.isCompleted) return;
    final controller = await _mapController.future;
    await controller.animateCamera(CameraUpdate.zoomBy(amount));
  }

  @override
  Widget build(BuildContext context) {
    final shipment = widget.shipment;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (useNativeGoogleMap)
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _initialCameraTarget(),
              zoom: 11,
            ),
            markers: _markers,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            scrollGesturesEnabled: widget.allowMapScrollGestures,
            gestureRecognizers: widget.allowMapScrollGestures
                ? <Factory<OneSequenceGestureRecognizer>>{
                    Factory<EagerGestureRecognizer>(
                      () => EagerGestureRecognizer(),
                    ),
                  }
                : const <Factory<OneSequenceGestureRecognizer>>{},
            onMapCreated: (controller) {
              if (!_mapController.isCompleted) {
                _mapController.complete(controller);
              }
              if (_markers.isNotEmpty) {
                _fitMapToMarkers(_markers);
              }
            },
          )
        else
          IgnorePointer(
            ignoring: !widget.allowMapScrollGestures,
            child: ShipmentsEmbeddedMapView(
              shipments: [shipment],
              onMarkerTap: (_) {},
              blockPointerEvents:
                  widget.blockMapGestures && widget.allowMapScrollGestures,
            ),
          ),
        if (!useNativeGoogleMap &&
            widget.blockMapGestures &&
            widget.allowMapScrollGestures)
          Positioned.fill(
            child: PointerInterceptor(child: SizedBox.expand()),
          ),
        if (useNativeGoogleMap && !_markersReady)
          ColoredBox(
            color: Colors.white.withValues(alpha: 0.55),
            child: const Center(
              child: CircularProgressIndicator(color: kSacredOrange),
            ),
          ),
        if (useNativeGoogleMap)
          Positioned(
            top: 14,
            right: 14,
            child: PointerInterceptor(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MapControlButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Zoom in',
                    onTap: () => _zoomBy(1),
                  ),
                  const SizedBox(height: 8),
                  MapControlButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Zoom out',
                    onTap: () => _zoomBy(-1),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
