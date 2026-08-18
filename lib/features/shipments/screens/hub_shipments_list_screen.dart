import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../../../core/config/maps_config.dart';
import '../../../core/theme/colors.dart';
import '../../../core/utils/maps_platform.dart';
import '../../../core/widgets/custom_text.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shipment_model.dart';
import '../models/shipment_status_option.dart';
import '../providers/hub_shipment_provider.dart';
import '../utils/map_marker_assets.dart';
import '../utils/shipment_map_markers.dart';
import '../widgets/shipment_filter_dialog.dart';
import '../widgets/shipments_embedded_map_view.dart';

class HubShipmentsListScreen extends StatefulWidget {
  const HubShipmentsListScreen({super.key});

  @override
  State<HubShipmentsListScreen> createState() => _HubShipmentsListScreenState();
}

class _HubShipmentsListScreenState extends State<HubShipmentsListScreen> {
  final Completer<GoogleMapController> _mapController =
      Completer<GoogleMapController>();

  Set<Marker> _markers = {};
  bool _markersReady = false;
  bool _isStatusMenuOpen = false;
  bool _isRouteTypeMenuOpen = false;
  bool _isFilterDialogOpen = false;
  String? _builtShipmentSignature;
  GoRouter? _goRouter;
  bool _isRouteCurrent = true;
  bool _allowSavingCamera = false;
  bool _isRestoringCamera = false;
  CameraPosition? _latestCameraPosition;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (!identical(_goRouter, router)) {
      _goRouter?.routerDelegate.removeListener(_onRouteChanged);
      _goRouter = router;
      _goRouter!.routerDelegate.addListener(_onRouteChanged);
    }
    _syncRouteVisibility();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _ensureShipmentsLoaded(),
    );
  }

  @override
  void dispose() {
    _goRouter?.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    _syncRouteVisibility();
  }

  void _syncRouteVisibility() {
    if (!mounted) return;
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (isCurrent == _isRouteCurrent) {
      return;
    }

    if (!isCurrent) {
      _allowSavingCamera = false;
    }

    setState(() {
      _isRouteCurrent = isCurrent;
    });
  }

  Future<void> _ensureShipmentsLoaded() async {
    if (!mounted) return;

    final shipmentProvider = context.read<HubShipmentProvider>();

    if (shipmentProvider.shipments.isEmpty && !shipmentProvider.isLoading) {
      await shipmentProvider.fetchShipments(
        includeStatusOptions: shipmentProvider.statusOptions.isEmpty,
      );
    } else if (shipmentProvider.shipments.isEmpty &&
        shipmentProvider.isLoading) {
      await shipmentProvider.fetchShipments(
        includeStatusOptions: shipmentProvider.statusOptions.isEmpty,
        force: true,
      );
    }

    if (!mounted) return;
    if (useNativeGoogleMap) {
      await _buildMarkers(shipmentProvider.shipments);
    } else {
      setState(() {
        _markersReady = true;
        _builtShipmentSignature = _shipmentSignature(
          shipmentProvider.shipments,
        );
      });
    }
  }

  Future<void> _buildMarkers(List<ShipmentModel> shipments) async {
    if (!mounted) return;

    setState(() => _markersReady = false);

    final pickupIcon = await ShipmentMapMarkers.pickupIcon();
    final dropOffIcon = await ShipmentMapMarkers.dropOffIcon();
    final markers = <Marker>{};

    for (final shipment in shipments) {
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
            consumeTapEvents: true,
            onTap: () => _openShipmentDetail(shipment.trackingId),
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
            consumeTapEvents: true,
            onTap: () => _openShipmentDetail(shipment.trackingId),
          ),
        );
      }
    }

    if (!mounted) return;

    setState(() {
      _markers = markers;
      _markersReady = true;
      _builtShipmentSignature = _shipmentSignature(shipments);
    });

    await _applyMapCamera();
  }

  Future<void> _openFilterDialog() async {
    setState(() => _isFilterDialogOpen = true);
    await showShipmentFilterDialog(context);
    if (mounted) {
      setState(() => _isFilterDialogOpen = false);
    }
  }

  void _onStatusFilterTap() {
    setState(() => _isStatusMenuOpen = true);
    _monitorFilterDropdownClose(() => _isStatusMenuOpen, (isOpen) {
      _isStatusMenuOpen = isOpen;
    });
  }

  void _onRouteTypeFilterTap() {
    setState(() => _isRouteTypeMenuOpen = true);
    _monitorFilterDropdownClose(() => _isRouteTypeMenuOpen, (isOpen) {
      _isRouteTypeMenuOpen = isOpen;
    });
  }

  void _monitorFilterDropdownClose(
    bool Function() isOpen,
    ValueChanged<bool> setOpen,
  ) {
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!mounted || !isOpen()) {
        return false;
      }

      final route = ModalRoute.of(context);
      if (route?.isCurrent ?? true) {
        setState(() => setOpen(false));
        return false;
      }

      return true;
    });
  }

  String _shipmentSignature(List<ShipmentModel> shipments) {
    return shipments.map((shipment) => shipment.trackingId).join(',');
  }

  Future<void> _fitMapToMarkers(Set<Marker> markers) async {
    if (!_mapController.isCompleted || markers.isEmpty) {
      return;
    }

    final controller = await _mapController.future;
    final bounds = boundsFromPoints(markers.map((marker) => marker.position));
    _isRestoringCamera = true;
    try {
      await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 72));
    } finally {
      _isRestoringCamera = false;
    }
  }

  CameraPosition _initialCameraPosition(HubShipmentProvider provider) {
    if (provider.hasSavedMapCamera) {
      return CameraPosition(
        target: LatLng(
          provider.mapCameraLatitude!,
          provider.mapCameraLongitude!,
        ),
        zoom: provider.mapCameraZoom!,
      );
    }

    return const CameraPosition(
      target: LatLng(
        MapsConfig.defaultLatitude,
        MapsConfig.defaultLongitude,
      ),
      zoom: 11,
    );
  }

  Future<void> _applyMapCamera() async {
    if (!_mapController.isCompleted) {
      return;
    }

    if (!mounted) return;
    final provider = context.read<HubShipmentProvider>();

    if (provider.hasSavedMapCamera) {
      // A newly created GoogleMap already uses [initialCameraPosition].
      // Calling moveCamera before the map has a real size can snap to max zoom.
      return;
    }

    if (_markers.isEmpty) {
      return;
    }

    await _fitMapToMarkers(_markers);
    _allowSavingCamera = true;
  }

  void _saveCameraIfAllowed(CameraPosition position) {
    if (!_allowSavingCamera ||
        _isRestoringCamera ||
        !_isRouteCurrent ||
        !mounted) {
      return;
    }

    context.read<HubShipmentProvider>().saveMapCamera(
      latitude: position.target.latitude,
      longitude: position.target.longitude,
      zoom: position.zoom,
    );
  }

  void _onEmbeddedCameraChanged(double latitude, double longitude, double zoom) {
    if (!mounted || !_isRouteCurrent) return;
    context.read<HubShipmentProvider>().saveMapCamera(
      latitude: latitude,
      longitude: longitude,
      zoom: zoom,
    );
  }

  void _persistCurrentCamera() {
    final position = _latestCameraPosition;
    if (position != null) {
      _saveCameraIfAllowed(position);
    }
    _allowSavingCamera = false;
  }

  void _openShipmentDetail(String trackingId) {
    if (!mounted) return;
    _persistCurrentCamera();
    _goRouter?.goNamed(
      'shipment-detail',
      pathParameters: {'trackingId': trackingId},
    );
  }

  Widget _buildHeader(HubShipmentProvider shipmentProvider) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const CustomText(
                      text: 'Shipments Map',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  elevation: 2,
                  child: _FilterIconButton(
                    hasActiveFilters: shipmentProvider.hasActiveAdvancedFilters,
                    onPressed: _openFilterDialog,
                  ),
                ),
                const SizedBox(width: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  elevation: 2,
                  child: IconButton(
                    tooltip: 'Shelves',
                    onPressed: () {
                      _persistCurrentCamera();
                      _goRouter?.goNamed('shelves');
                    },
                    icon: const Icon(
                      Icons.inventory_2_outlined,
                      color: kTextDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  elevation: 2,
                  child: IconButton(
                    tooltip: 'Logout',
                    onPressed: () {
                      context.read<AuthProvider>().logout();
                      _goRouter?.goNamed('login');
                    },
                    icon: const Icon(Icons.logout, color: kTextDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: PointerInterceptor(
                      child: _RouteTypeFilter(
                        value: shipmentProvider.routeTypeFilter,
                        onTap: _onRouteTypeFilterTap,
                        onChanged: (value) {
                          setState(() => _isRouteTypeMenuOpen = false);
                          shipmentProvider.setRouteTypeFilter(value);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PointerInterceptor(
                      child: _StatusFilter(
                        value: shipmentProvider.statusFilter,
                        statusOptions: shipmentProvider.statusOptions,
                        onChanged: (value) {
                          setState(() => _isStatusMenuOpen = false);
                          shipmentProvider.setStatusFilter(value);
                        },
                        onTap: _onStatusFilterTap,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapLayer({
    required List<ShipmentModel> shipments,
    required String signature,
    required bool showMapLoading,
    required bool blockMapGestures,
  }) {
    final gesturesBlocked = blockMapGestures || !_isRouteCurrent;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: useNativeGoogleMap
              ? GoogleMap(
                  initialCameraPosition: _initialCameraPosition(
                    context.read<HubShipmentProvider>(),
                  ),
                  markers: _markers,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  scrollGesturesEnabled: !gesturesBlocked,
                  zoomGesturesEnabled: !gesturesBlocked,
                  rotateGesturesEnabled: !gesturesBlocked,
                  tiltGesturesEnabled: !gesturesBlocked,
                  onCameraMoveStarted: () {
                    if (_isRouteCurrent && !_isRestoringCamera) {
                      _allowSavingCamera = true;
                    }
                  },
                  onCameraMove: (position) {
                    if (!_isRouteCurrent || _isRestoringCamera) {
                      return;
                    }
                    _latestCameraPosition = position;
                  },
                  onCameraIdle: () {
                    if (!_isRouteCurrent || _isRestoringCamera) {
                      return;
                    }
                    final position = _latestCameraPosition;
                    if (position != null) {
                      _saveCameraIfAllowed(position);
                    }
                  },
                  onMapCreated: (controller) {
                    if (!_mapController.isCompleted) {
                      _mapController.complete(controller);
                    }
                    _applyMapCamera();
                  },
                )
              : ShipmentsEmbeddedMapView(
                  shipments: shipments,
                  onMarkerTap: _openShipmentDetail,
                  blockPointerEvents: gesturesBlocked,
                  initialLatitude: context
                      .read<HubShipmentProvider>()
                      .mapCameraLatitude,
                  initialLongitude: context
                      .read<HubShipmentProvider>()
                      .mapCameraLongitude,
                  initialZoom: context.read<HubShipmentProvider>().mapCameraZoom,
                  onCameraChanged: _onEmbeddedCameraChanged,
                ),
        ),
        if (gesturesBlocked && !useNativeGoogleMap)
          Positioned.fill(child: PointerInterceptor(child: SizedBox.expand())),
        if (showMapLoading)
          const ColoredBox(
            color: Color(0x88FFFFFF),
            child: Center(child: CircularProgressIndicator(color: kRed)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final shipmentProvider = context.watch<HubShipmentProvider>();
    final isLoading = shipmentProvider.isLoading;
    final errorMessage = shipmentProvider.errorMessage;
    final shipments = shipmentProvider.shipments;

    final signature = _shipmentSignature(shipments);
    if (useNativeGoogleMap &&
        shipments.isNotEmpty &&
        signature != _builtShipmentSignature) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _buildMarkers(shipments),
      );
    } else if (!useNativeGoogleMap && signature != _builtShipmentSignature) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _builtShipmentSignature = signature);
      });
    }

    final showMapLoading =
        useNativeGoogleMap &&
        (isLoading || (shipments.isNotEmpty && !_markersReady));

    return Scaffold(
      backgroundColor: kBackground,
      body: Column(
        children: [
          PointerInterceptor(child: _buildHeader(shipmentProvider)),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildMapLayer(
                  shipments: shipments,
                  signature: signature,
                  showMapLoading: showMapLoading,
                  blockMapGestures:
                      _isStatusMenuOpen ||
                      _isRouteTypeMenuOpen ||
                      _isFilterDialogOpen,
                ),
                if (errorMessage != null && shipments.isEmpty)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SafeArea(
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomText(
                              text: errorMessage,
                              fontSize: 14,
                              color: kRed,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: _ensureShipmentsLoaded,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (!isLoading && shipments.isEmpty && errorMessage == null)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SafeArea(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const CustomText(text: 'No shipments found'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterIconButton extends StatelessWidget {
  const _FilterIconButton({
    required this.hasActiveFilters,
    required this.onPressed,
  });

  final bool hasActiveFilters;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Filters',
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.filter_list, color: kTextDark),
          if (hasActiveFilters)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: kRed,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RouteTypeFilter extends StatelessWidget {
  const _RouteTypeFilter({
    required this.value,
    required this.onChanged,
    this.onTap,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final VoidCallback? onTap;

  static const _options = <(String?, String)>[
    (null, 'All routes'),
    ('same_governorate', 'Same Governorate'),
    ('inter_governorate', 'Inter Governorate'),
  ];

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      value: value,
      isExpanded: true,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: 'Route type',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGray),
        ),
      ),
      items: _options
          .map(
            (option) => DropdownMenuItem<String?>(
              value: option.$1,
              child: Text(option.$2, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({
    required this.value,
    required this.statusOptions,
    required this.onChanged,
    this.onTap,
  });

  final String? value;
  final List<ShipmentStatusOption> statusOptions;
  final ValueChanged<String?> onChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      value: value,
      isExpanded: true,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: 'Status',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGray),
        ),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All statuses', overflow: TextOverflow.ellipsis),
        ),
        ...statusOptions.map(
          (status) => DropdownMenuItem<String?>(
            value: status.statusKey,
            child: Text(status.label, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }
}
