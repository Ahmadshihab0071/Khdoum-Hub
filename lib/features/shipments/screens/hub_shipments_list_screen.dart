import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../../../core/config/maps_config.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/maps_platform.dart';
import '../../../core/widgets/khdoum_top_bar.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/shipment_model.dart';
import '../models/shipment_status_option.dart';
import '../providers/hub_shipment_provider.dart';
import '../utils/map_marker_assets.dart';
import '../utils/shipment_map_markers.dart';
import '../utils/shipment_filter_applicator.dart';
import '../utils/shipment_map_markers_data.dart';
import '../utils/tracking_status_display_label.dart';
import '../widgets/shipment_filter_dialog.dart';
import '../widgets/status_filter_menu.dart';
import '../widgets/shipments_embedded_map_view.dart';

class HubShipmentsListScreen extends StatefulWidget {
  const HubShipmentsListScreen({super.key});

  @override
  State<HubShipmentsListScreen> createState() => _HubShipmentsListScreenState();
}

class _HubShipmentsListScreenState extends State<HubShipmentsListScreen> {
  final Completer<GoogleMapController> _mapController =
      Completer<GoogleMapController>();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  Set<Marker> _markers = {};
  bool _markersReady = false;
  bool _isStatusMenuOpen = false;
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
    final provider = context.read<HubShipmentProvider>();
    _searchController.text = provider.shipmentFilter.searchQuery ?? '';
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _ensureShipmentsLoaded(),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _goRouter?.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    _syncRouteVisibility();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncRouteVisibility();
    });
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
            infoWindow: InfoWindow(
              title: shipmentMarkerWindowTitle(shipment, 'pickup'),
              snippet: shipmentMarkerWindowSnippet(shipment, 'pickup'),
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
            infoWindow: InfoWindow(
              title: shipmentMarkerWindowTitle(shipment, 'dropoff'),
              snippet: shipmentMarkerWindowSnippet(shipment, 'dropoff'),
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

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      context.read<HubShipmentProvider>().setSearchQuery(value);
    });
  }

  void _submitSearch() {
    _searchDebounce?.cancel();
    context.read<HubShipmentProvider>().setSearchQuery(_searchController.text);
  }

  void _clearAll() {
    _searchDebounce?.cancel();
    _searchController.clear();
    context.read<HubShipmentProvider>().clearAllFilters();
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

  void _onEmbeddedCameraChanged(
    double latitude,
    double longitude,
    double zoom,
  ) {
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

  Future<void> _zoomBy(double amount) async {
    if (!useNativeGoogleMap || !_mapController.isCompleted) return;
    final controller = await _mapController.future;
    await controller.animateCamera(CameraUpdate.zoomBy(amount));
  }

  Future<void> _fitAll() async {
    if (!useNativeGoogleMap) return;
    await _fitMapToMarkers(_markers);
  }

  // ---------------------------------------------------------------------------
  // Map
  // ---------------------------------------------------------------------------

  Widget _buildMapLayer({
    required List<ShipmentModel> shipments,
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
                  // The map sits inside a scrolling page: let it own its drags.
                  gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                    Factory<EagerGestureRecognizer>(
                      () => EagerGestureRecognizer(),
                    ),
                  },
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
          ColoredBox(
            color: Colors.white.withValues(alpha: 0.55),
            child: const Center(
              child: CircularProgressIndicator(color: kSacredOrange),
            ),
          ),
        if (useNativeGoogleMap)
          Positioned(
            top: 16,
            right: 16,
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
                  const SizedBox(height: 8),
                  MapControlButton(
                    icon: Icons.fit_screen_rounded,
                    tooltip: 'Fit all shipments',
                    onTap: _fitAll,
                  ),
                ],
              ),
            ),
          ),
        Positioned(
          left: 16,
          bottom: 16,
          child: PointerInterceptor(child: const MapLegend()),
        ),
      ],
    );
  }

  Widget _buildMapCard({
    required List<ShipmentModel> shipments,
    required bool isLoading,
    required String? errorMessage,
    required bool showMapLoading,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: ColoredBox(
        color: const Color(0xffF4F0E7),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildMapLayer(
              shipments: shipments,
              showMapLoading: showMapLoading,
              blockMapGestures: _isStatusMenuOpen || _isFilterDialogOpen,
            ),
            if (errorMessage != null && shipments.isEmpty)
              Align(
                alignment: Alignment.center,
                child: PointerInterceptor(
                  child: _MapNotice(
                    message: errorMessage,
                    actionLabel: 'Retry',
                    onAction: _ensureShipmentsLoaded,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final routeIsCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (routeIsCurrent != _isRouteCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncRouteVisibility();
      });
    }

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

    final filter = shipmentProvider.shipmentFilter;
    final advancedCount = (filter.pickupDate != null ? 1 : 0) +
        (filter.dropoffDate != null ? 1 : 0) +
        (filter.unassignedOnly ? 1 : 0);
    final hasAnyFilter = shipmentProvider.routeTypeFilter != null ||
        shipmentProvider.statusFilter != null ||
        filter.hasActiveFilters;

    final needCourier = shipments.where(_needsCourier).length;
    final interGovernorate = shipments.where(_isInterGovernorate).length;

    return KhdoumPage(
      children: [
        const PageTitle(
          title: 'Shipments',
          accent: 'map',
          subtitle: 'Track pickups and drop-offs in real time.',
        ),
        KhdoumTopBar(
          current: HubSection.shipments,
          onBeforeNavigate: _persistCurrentCamera,
        ),
        _SearchToolbar(
          controller: _searchController,
          onChanged: _onSearchChanged,
          onSubmit: _submitSearch,
          onOpenFilters: _openFilterDialog,
          activeFilterCount: advancedCount,
        ),
        StatTileRow(
          tiles: [
            StatTile(
              tone: TileTone.orange,
              icon: (c) => BrandIcon(AppAssets.shipments, color: c),
              value: '${shipments.length}',
              label: 'Shipments on map',
            ),
            StatTile(
              tone: TileTone.navy,
              icon: (c) => BrandIcon(AppAssets.couriers, color: c),
              value: '$needCourier',
              label: 'Need a courier',
            ),
            StatTile(
              tone: TileTone.sand,
              icon: (c) => BrandIcon(AppAssets.routes, color: c),
              value: '$interGovernorate',
              label: 'Inter governorate',
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            KSegmented<String?>(
              value: shipmentProvider.routeTypeFilter,
              options: const [
                (null, 'All routes'),
                ('same_governorate', 'Same governorate'),
                ('inter_governorate', 'Inter governorate'),
              ],
              onChanged: shipmentProvider.setRouteTypeFilter,
            ),
            _StatusFilter(
              value: shipmentProvider.statusFilter,
              statusOptions: shipmentProvider.statusOptions,
              onTap: _onStatusFilterTap,
              onChanged: (value) {
                setState(() => _isStatusMenuOpen = false);
                shipmentProvider.setStatusFilter(value);
              },
            ),
            _QuickFilterButton(
              label: 'Unassigned Shipments',
              color: kDeepNavy,
              selected: filter.placedOnly,
              icon: (c) => BrandIcon(AppAssets.couriers, color: c, size: 18),
              onTap: () => shipmentProvider.setPlacedOnly(!filter.placedOnly),
            ),
            _QuickFilterButton(
              label: 'Returned Shipments',
              color: kSacredOrange,
              selected: filter.returnedOnly,
              icon: (c) => Icon(Icons.assignment_return_rounded, color: c, size: 18),
              onTap: () => shipmentProvider.setReturnedOnly(!filter.returnedOnly),
            ),
            _QuickFilterButton(
              label: 'Delivered Shipments',
              color: kSuccess,
              selected: filter.deliveredOnly,
              icon: (c) => Icon(Icons.task_alt_rounded, color: c, size: 18),
              onTap: () => shipmentProvider.setDeliveredOnly(!filter.deliveredOnly),
            ),
            if (hasAnyFilter)
              KButton(
                label: 'Clear',
                small: true,
                tone: KButtonTone.white,
                icon: (c) => Icon(Icons.close_rounded, color: c, size: 18),
                onTap: _clearAll,
              ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1000;
            final panel = _ShipmentPanel(
              shipments: shipments,
              isLoading: isLoading,
              onOpen: _openShipmentDetail,
              scrollableHeight: wide ? null : 420,
            );

            if (wide) {
              final mapWidth = constraints.maxWidth - 380;
              final height = (mapWidth * 0.6).clamp(460.0, 640.0);
              return SizedBox(
                height: height,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _buildMapCard(
                        shipments: shipments,
                        isLoading: isLoading,
                        errorMessage: errorMessage,
                        showMapLoading: showMapLoading,
                      ),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(width: 360, child: panel),
                  ],
                ),
              );
            }

            final phone = constraints.maxWidth < KBreakpoints.phone;
            final mapHeight = math.min(
              560.0,
              math.max(300.0, constraints.maxWidth * (phone ? 0.95 : 0.6)),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: mapHeight,
                  child: _buildMapCard(
                    shipments: shipments,
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                    showMapLoading: showMapLoading,
                  ),
                ),
                const SizedBox(height: 20),
                panel,
              ],
            );
          },
        ),
      ],
    );
  }
}

bool _needsCourier(ShipmentModel shipment) => ShipmentFilterApplicator.isShipmentPlaced(shipment);

bool _isInterGovernorate(ShipmentModel shipment) {
  final route = (shipment.routeType ?? '').toLowerCase();
  if (route.contains('inter')) return true;
  if (route.contains('same')) return false;
  final from = (shipment.pickupGovernorate ?? '').trim().toLowerCase();
  final to = (shipment.dropOffGovernorate ?? '').trim().toLowerCase();
  return from.isNotEmpty && to.isNotEmpty && from != to;
}

// -----------------------------------------------------------------------------
// Toolbar
// -----------------------------------------------------------------------------

class _SearchToolbar extends StatelessWidget {
  const _SearchToolbar({
    required this.controller,
    required this.onChanged,
    required this.onSubmit,
    required this.onOpenFilters,
    required this.activeFilterCount,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;
  final VoidCallback onOpenFilters;
  final int activeFilterCount;

  @override
  Widget build(BuildContext context) {
    final search = Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              onSubmitted: (_) => onSubmit(),
              textInputAction: TextInputAction.search,
              cursorColor: kDeepNavy,
              style: AppTextStyles.body(fontSize: 18, color: kDeepNavy),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                hintText: 'Search by recipient name or phone number',
                hintStyle: AppTextStyles.hint(fontSize: 18),
              ),
            ),
          ),
          KButton(
            label: 'Search',
            icon: (c) => Icon(Icons.search_rounded, color: c, size: 20),
            onTap: onSubmit,
          ),
        ],
      ),
    );

    final filters = KButton(
      label: 'Filters',
      tone: KButtonTone.navy,
      icon: (c) => Icon(Icons.filter_list_rounded, color: c, size: 20),
      trailing: activeFilterCount > 0 ? CountBadge(activeFilterCount) : null,
      onTap: onOpenFilters,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerLeft, child: filters),
            ],
          );
        }
        return Row(
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: search,
              ),
            ),
            const SizedBox(width: 12),
            filters,
          ],
        );
      },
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

  Future<void> _openMenu(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    onTap?.call();
    final known = value == null || statusOptions.any((s) => s.statusKey == value);
    final result = await showStatusFilterMenu(
      context,
      anchor: anchor,
      selectedStatusKey: known ? value : null,
      statusOptions: statusOptions,
    );
    if (result != null) {
      onChanged(result.statusKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final known = value == null || statusOptions.any((s) => s.statusKey == value);
    final selectedLabel = known && value != null
        ? statusOptions.firstWhere((s) => s.statusKey == value).label
        : 'All statuses';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openMenu(context),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 50,
          constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
          padding: const EdgeInsets.only(left: 22, right: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedLabel,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.strong(fontSize: 17),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, color: kDeepNavy),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact, coloured toggle pill for the quick shipment filters.
/// Always filled with [color]; a navy (orange on navy) border marks it as [selected].
class _QuickFilterButton extends StatelessWidget {
  const _QuickFilterButton({
    required this.label,
    required this.color,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final Widget Function(Color color) icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const fg = Colors.white;
    return Material(
      color: color,
      shape: StadiumBorder(
        side: BorderSide(
          // Navy ring marks the selected pill; the navy pill uses orange.
          color: selected ? (color == kDeepNavy ? kSacredOrange : kDeepNavy) : color,
          width: 3,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: Center(child: icon(fg)),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  maxLines: 1,
                  style: AppTextStyles.strong(fontSize: 15, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Navy shipment list panel
// -----------------------------------------------------------------------------

class _ShipmentPanel extends StatelessWidget {
  const _ShipmentPanel({
    required this.shipments,
    required this.isLoading,
    required this.onOpen,
    this.scrollableHeight,
  });

  final List<ShipmentModel> shipments;
  final bool isLoading;
  final ValueChanged<String> onOpen;

  /// When set, the list scrolls inside this height (stacked layout).
  final double? scrollableHeight;

  @override
  Widget build(BuildContext context) {
    Widget list;
    if (isLoading && shipments.isEmpty) {
      list = const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: kSacredOrange)),
      );
    } else if (shipments.isEmpty) {
      list = Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
        child: Text(
          'No shipments found. Clear the search or filters to see more.',
          textAlign: TextAlign.center,
          style: AppTextStyles.body(fontSize: 17, color: kMutedOnNavy),
        ),
      );
    } else {
      list = ListView.separated(
        padding: EdgeInsets.zero,
        shrinkWrap: scrollableHeight != null,
        itemCount: shipments.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _ShipmentRow(
          shipment: shipments[index],
          onTap: () => onOpen(shipments[index].trackingId),
        ),
      );
      list = scrollableHeight == null
          ? list
          : ConstrainedBox(
              constraints: BoxConstraints(maxHeight: scrollableHeight!),
              child: list,
            );
    }

    return PointerInterceptor(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: kDeepNavy,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: scrollableHeight == null ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const BrandIcon(AppAssets.shipments, size: 22, color: kSignalOrange),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SHIPMENTS', style: AppTextStyles.heading(fontSize: 24, color: kCream)),
                    const SizedBox(height: 4),
                    Text(
                      '${shipments.length} ON THE MAP',
                      style: AppTextStyles.eyebrow(fontSize: 11, color: kMutedOnNavy),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (scrollableHeight == null) Expanded(child: list) else list,
          ],
        ),
      ),
    );
  }
}

class _ShipmentRow extends StatefulWidget {
  const _ShipmentRow({required this.shipment, required this.onTap});

  final ShipmentModel shipment;
  final VoidCallback onTap;

  @override
  State<_ShipmentRow> createState() => _ShipmentRowState();
}

class _ShipmentRowState extends State<_ShipmentRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final shipment = widget.shipment;
    final needsCourier = _needsCourier(shipment);
    final status = trackingStatusDisplayLabel(shipment.status);
    final from = _orDash(shipment.pickupGovernorate);
    final to = _orDash(shipment.dropOffGovernorate);
    final name = shipment.recipientName.trim().isEmpty
        ? shipment.trackingId
        : shipment.recipientName;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: _hover ? kNavy3 : kNavy2,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Tooltip(
                  message: needsCourier ? 'Needs a courier' : 'Courier assigned',
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: needsCourier ? kSacredOrange : kSuccess,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.strong(fontSize: 18, color: kCream),
                      ),
                      Text(
                        '$from → $to${status.isEmpty ? '' : ' · $status'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body(fontSize: 14, color: kMutedOnNavy),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: kNavy3,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.chevron_right_rounded, color: kCream, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _orDash(String? value) {
  final v = (value ?? '').trim();
  return v.isEmpty ? '—' : v;
}

class _MapNotice extends StatelessWidget {
  const _MapNotice({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      constraints: const BoxConstraints(maxWidth: 420),
      decoration: BoxDecoration(
        color: kDeepNavy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.body(fontSize: 17, color: kCream),
          ),
          const SizedBox(height: 14),
          KButton(label: actionLabel, small: true, onTap: onAction),
        ],
      ),
    );
  }
}
