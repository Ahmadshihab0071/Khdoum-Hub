import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/governorate_model.dart';
import '../services/address_lookup_service.dart';

/// State for the "select address on map" dialog: map centre, the address
/// resolved for it, place search and the matching hub governorate.
class AddressPickerProvider extends ChangeNotifier {
  AddressPickerProvider({
    required double initialLatitude,
    required double initialLongitude,
    required List<GovernorateModel> governorates,
    AddressLookupService? lookupService,
  })  : _latitude = initialLatitude,
        _longitude = initialLongitude,
        _governorates = governorates,
        _lookupService = lookupService ?? AddressLookupService() {
    _resolveCenter();
  }

  final AddressLookupService _lookupService;
  final List<GovernorateModel> _governorates;

  double _latitude;
  double _longitude;
  AddressLookupResult? _result;
  String? _governorateId;
  bool _isResolving = false;
  bool _isSearching = false;
  List<AddressLookupResult> _searchResults = const [];
  int _cameraRevision = 0;
  Timer? _debounce;
  Timer? _searchDebounce;
  int _requestId = 0;
  bool _disposed = false;

  double get latitude => _latitude;
  double get longitude => _longitude;
  AddressLookupResult? get result => _result;
  String? get governorateId => _governorateId;
  bool get isResolving => _isResolving;
  bool get isSearching => _isSearching;
  List<AddressLookupResult> get searchResults => _searchResults;

  /// Bumped when the map must jump to a new centre (e.g. a search result).
  int get cameraRevision => _cameraRevision;

  String? get governorateName {
    final id = _governorateId;
    if (id == null) return null;
    return _governorates.where((g) => g.id == id).firstOrNull?.name;
  }

  /// Called as the map centre moves; the address lookup is debounced.
  void onCenterChanged(double latitude, double longitude) {
    if ((latitude - _latitude).abs() < 1e-7 && (longitude - _longitude).abs() < 1e-7) return;
    _latitude = latitude;
    _longitude = longitude;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _resolveCenter);
  }

  /// Search as the user types (debounced; Nominatim allows ~1 request/sec).
  void onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 700), () => search(query));
  }

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = const [];
      _notify();
      return;
    }
    _isSearching = true;
    _notify();
    try {
      _searchResults = await _lookupService.search(query);
    } catch (_) {
      _searchResults = const [];
    } finally {
      _isSearching = false;
      _notify();
    }
  }

  void selectSearchResult(AddressLookupResult place) {
    _debounce?.cancel();
    _latitude = place.latitude;
    _longitude = place.longitude;
    _searchResults = const [];
    _cameraRevision++;
    _setResult(place);
  }

  /// `variables.address` exactly as the Courier app sends it.
  Map<String, dynamic>? buildAddress() {
    final id = _governorateId;
    if (id == null || id.isEmpty) return null;
    final result = _result;
    return {
      'governorateId': id,
      'latitude': _latitude,
      'longitude': _longitude,
      if ((result?.district ?? '').isNotEmpty) 'district': result!.district,
      if ((result?.streetName ?? '').isNotEmpty) 'streetName': result!.streetName,
      if ((result?.formattedAddress ?? '').isNotEmpty) 'formattedAddress': result!.formattedAddress,
    };
  }

  Future<void> _resolveCenter() async {
    final requestId = ++_requestId;
    _isResolving = true;
    _notify();
    AddressLookupResult? found;
    try {
      found = await _lookupService.reverse(_latitude, _longitude);
    } catch (_) {
      found = null;
    }
    if (requestId != _requestId) return;
    _isResolving = false;
    _setResult(found);
  }

  void _setResult(AddressLookupResult? found) {
    _result = found;
    _governorateId = found == null ? null : _matchGovernorate(found.governorateCandidates);
    _notify();
  }

  String? _matchGovernorate(List<String> candidates) {
    String norm(String v) => v
        .toLowerCase()
        .replaceAll(RegExp(r'\b(governorate|province|muhafazat|state|division|district)\b'), '')
        .replaceAll(RegExp(r'[^a-z0-9؀-ۿ]+'), ' ')
        .trim();

    for (final candidate in candidates) {
      final c = norm(candidate);
      if (c.isEmpty) continue;
      for (final g in _governorates) {
        if (g.id.isEmpty) continue;
        final name = norm(g.name);
        final code = norm(g.code ?? '');
        if (name.isNotEmpty && (name == c || name.contains(c) || c.contains(name))) return g.id;
        if (code.isNotEmpty && code == c) return g.id;
      }
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _searchDebounce?.cancel();
    super.dispose();
  }
}
