import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/shipment_filter.dart';
import '../models/shipment_model.dart';
import '../models/shipment_status_option.dart';
import '../services/hub_shipment_service.dart';
import '../utils/shipment_filter_applicator.dart';

class HubShipmentProvider extends ChangeNotifier {
  HubShipmentProvider({required HubShipmentService hubShipmentService})
    : _hubShipmentService = hubShipmentService;

  final HubShipmentService _hubShipmentService;

  bool _isLoading = false;
  String? _errorMessage;

  String? _routeTypeFilter;
  String? _statusFilter;
  ShipmentFilter _shipmentFilter = ShipmentFilter.empty;
  int _currentPage = 1;
  int _pageLimit = 10;

  final List<ShipmentModel> _shipments = [];
  final List<ShipmentModel> _rawShipments = [];
  final Map<String, ShipmentModel> _shipmentDetails = {};
  final List<CourierModel> _couriers = [];
  List<ShipmentStatusOption> _statusOptions = [];

  bool _isCourierLoading = false;
  String? _courierErrorMessage;
  String _courierSearchQuery = '';
  Timer? _courierSearchDebounce;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get routeTypeFilter => _routeTypeFilter;
  String? get statusFilter => _statusFilter;
  ShipmentFilter get shipmentFilter => _shipmentFilter;
  bool get hasActiveAdvancedFilters => _shipmentFilter.hasActiveFilters;
  int get currentPage => _currentPage;
  int get pageLimit => _pageLimit;

  List<ShipmentModel> get shipments => List.unmodifiable(_shipments);
  List<ShipmentModel> get rawShipments => List.unmodifiable(_rawShipments);

  List<String> get governorateOptions =>
      _collectDistinctStringValues((shipment) => [
        shipment.pickupGovernorate,
        shipment.dropOffGovernorate,
      ]);

  List<String> get departureCountryOptions => _collectDistinctStringValues(
    (shipment) => [shipment.departureCountry],
  );

  List<String> get arrivalCountryOptions => _collectDistinctStringValues(
    (shipment) => [shipment.arrivalCountry],
  );

  List<CourierModel> get couriers => List.unmodifiable(_couriers);
  List<ShipmentStatusOption> get statusOptions =>
      List.unmodifiable(_statusOptions);

  bool get isCourierLoading => _isCourierLoading;
  String? get courierErrorMessage => _courierErrorMessage;
  String get courierSearchQuery => _courierSearchQuery;

  double? _mapCameraLatitude;
  double? _mapCameraLongitude;
  double? _mapCameraZoom;

  double? get mapCameraLatitude => _mapCameraLatitude;
  double? get mapCameraLongitude => _mapCameraLongitude;
  double? get mapCameraZoom => _mapCameraZoom;

  bool get hasSavedMapCamera =>
      _mapCameraLatitude != null &&
      _mapCameraLongitude != null &&
      _mapCameraZoom != null;

  void saveMapCamera({
    required double latitude,
    required double longitude,
    required double zoom,
  }) {
    _mapCameraLatitude = latitude;
    _mapCameraLongitude = longitude;
    _mapCameraZoom = zoom;
  }

  void _clearMapCamera() {
    _mapCameraLatitude = null;
    _mapCameraLongitude = null;
    _mapCameraZoom = null;
  }

  void prepareForSession({bool showLoading = false}) {
    _courierSearchDebounce?.cancel();
    _shipments.clear();
    _rawShipments.clear();
    _shipmentDetails.clear();
    _couriers.clear();
    _statusOptions = [];
    _routeTypeFilter = null;
    _statusFilter = null;
    _shipmentFilter = ShipmentFilter.empty;
    _currentPage = 1;
    _errorMessage = null;
    _isLoading = showLoading;
    _isCourierLoading = false;
    _courierErrorMessage = null;
    _courierSearchQuery = '';
    _clearMapCamera();
    notifyListeners();
  }

  Future<void> fetchShipments({
    bool includeStatusOptions = false,
    bool force = false,
  }) async {
    if (_isLoading && !force) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (includeStatusOptions && _statusOptions.isEmpty) {
        _statusOptions = await _hubShipmentService.getShipmentStatuses();
      }

      final shipments = await _hubShipmentService.getHubShipments(
        routeType: _routeTypeFilter,
        status: _statusFilter,
        page: _currentPage,
        limit: _pageLimit,
      );
      _rawShipments
        ..clear()
        ..addAll(shipments);
      _shipments
        ..clear()
        ..addAll(_applyClientSideFilters(shipments));

      for (final shipment in shipments) {
        _shipmentDetails[shipment.trackingId] = shipment;
        _cacheCourierFromShipment(shipment);
      }
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Unable to load shipments.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setRouteTypeFilter(String? value) {
    _routeTypeFilter = value;
    _currentPage = 1;
    fetchShipments(force: true);
  }

  void setStatusFilter(String? value) {
    _statusFilter = value;
    _currentPage = 1;
    fetchShipments(force: true);
  }

  void applyShipmentFilter(ShipmentFilter filter) {
    _shipmentFilter = filter;
    _currentPage = 1;
    _shipments
      ..clear()
      ..addAll(_applyClientSideFilters(_rawShipments));
    notifyListeners();
  }

  void clearAllFilters() {
    _routeTypeFilter = null;
    _statusFilter = null;
    _shipmentFilter = ShipmentFilter.empty;
    _currentPage = 1;
    fetchShipments(force: true);
  }

  void resetFilters() {
    clearAllFilters();
  }

  List<ShipmentModel> _applyClientSideFilters(List<ShipmentModel> shipments) {
    // TODO: move to server-side filtering once API supports advanced filter params.
    return ShipmentFilterApplicator.apply(shipments, _shipmentFilter);
  }

  List<String> _collectDistinctStringValues(
    Iterable<String?> Function(ShipmentModel shipment) valuesForShipment,
  ) {
    final values = <String>{};
    for (final shipment in _rawShipments) {
      for (final value in valuesForShipment(shipment)) {
        if (value != null && value.trim().isNotEmpty) {
          values.add(value.trim());
        }
      }
    }
    final sorted = values.toList()..sort();
    return sorted;
  }

  void clear() {
    _courierSearchDebounce?.cancel();
    _shipments.clear();
    _rawShipments.clear();
    _shipmentDetails.clear();
    _couriers.clear();
    _statusOptions = [];
    _routeTypeFilter = null;
    _statusFilter = null;
    _shipmentFilter = ShipmentFilter.empty;
    _currentPage = 1;
    _errorMessage = null;
    _isLoading = false;
    _isCourierLoading = false;
    _courierErrorMessage = null;
    _courierSearchQuery = '';
    _clearMapCamera();
    notifyListeners();
  }

  ShipmentModel? getShipmentById(String trackingId) {
    for (final shipment in _shipments) {
      if (shipment.trackingId == trackingId) {
        return shipment;
      }
    }
    return _shipmentDetails[trackingId];
  }

  CourierModel? getCourierById(String? courierId) {
    if (courierId == null) return null;
    try {
      return _couriers.firstWhere((courier) => courier.userId == courierId);
    } catch (_) {
      return null;
    }
  }

  String courierDisplayName(String? courierId) {
    final courier = getCourierById(courierId);
    if (courier == null) return 'Unassigned';
    final phone = courier.phone;
    if (phone != null && phone.isNotEmpty) {
      return '${courier.name} ($phone)';
    }
    if (courier.vehicleType.isNotEmpty) {
      return '${courier.name} (${courier.vehicleType})';
    }
    return courier.name;
  }

  Future<void> fetchShipmentDetail(String trackingId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final shipment = await _hubShipmentService.getShipmentDetail(trackingId);
      _upsertShipment(shipment);
      _cacheCourierFromShipment(shipment);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Unable to load shipment details.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchCouriers({String? search}) async {
    _isCourierLoading = true;
    notifyListeners();

    try {
      final couriers = await _hubShipmentService.getCouriers(
        search: search,
        limit: 100,
      );
      _couriers
        ..clear()
        ..addAll(couriers);
      _courierErrorMessage = null;

      final parsed = couriers.map((c) => c.toJson()).toList();
      debugPrint(
        'Couriers loaded for selection (${parsed.length}):\n'
        '${const JsonEncoder.withIndent('  ').convert(parsed)}',
      );
    } on ApiException catch (error) {
      _courierErrorMessage = error.message;
    } catch (_) {
      _courierErrorMessage = 'Unable to load couriers.';
    } finally {
      _isCourierLoading = false;
      notifyListeners();
    }
  }

  void updateCourierSearch(String query) {
    _courierSearchQuery = query;
    notifyListeners();

    _courierSearchDebounce?.cancel();
    _courierSearchDebounce = Timer(const Duration(milliseconds: 300), () {
      fetchCouriers(search: query.trim().isEmpty ? null : query.trim());
    });
  }

  Future<void> fetchStatusOptions() async {
    try {
      _statusOptions = await _hubShipmentService.getShipmentStatuses();
      notifyListeners();
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
    } catch (_) {
      _errorMessage = 'Unable to load status options.';
      notifyListeners();
    }
  }

  Future<bool> confirmAssignCourier({
    required String trackingId,
    required String courierId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _hubShipmentService.assignCourier(trackingId, courierId);
      await _refreshShipmentDetailSilently(trackingId);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to assign courier.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> confirmUpdateStatus({
    required String trackingId,
    String? statusKey,
    String? actionKey,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _hubShipmentService.updateShipmentStatus(
        trackingId,
        statusKey: statusKey,
        actionKey: actionKey,
      );
      await _refreshShipmentDetailSilently(trackingId);
      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message;
      return false;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to update shipment status.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshShipmentDetailSilently(String trackingId) async {
    try {
      final shipment = await _hubShipmentService.getShipmentDetail(trackingId);
      _upsertShipment(shipment);
      _cacheCourierFromShipment(shipment);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Unable to refresh shipment details.';
    }
  }

  void _upsertShipment(ShipmentModel shipment) {
    _shipmentDetails[shipment.trackingId] = shipment;

    final index = _shipments.indexWhere(
      (item) => item.trackingId == shipment.trackingId,
    );
    if (index == -1) {
      _shipments.add(shipment);
    } else {
      _shipments[index] = shipment;
    }
  }

  void _cacheCourierFromShipment(ShipmentModel shipment) {
    final courier = shipment.assignedCourier;
    if (courier == null || courier.userId.isEmpty) return;
    if (getCourierById(courier.userId) != null) return;
    _couriers.add(courier);
  }

  @override
  void dispose() {
    _courierSearchDebounce?.cancel();
    super.dispose();
  }
}
