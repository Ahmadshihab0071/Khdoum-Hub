import 'package:flutter/material.dart';

import '../models/shipment_status_option.dart';

/// State for the searchable "All statuses" filter menu: the search text and
/// the status options that match it.
class StatusFilterSearchProvider extends ChangeNotifier {
  StatusFilterSearchProvider({required List<ShipmentStatusOption> statusOptions})
      : _statusOptions = statusOptions;

  final List<ShipmentStatusOption> _statusOptions;
  final TextEditingController searchController = TextEditingController();

  String _query = '';

  String get query => _query;

  bool get isSearching => _query.isNotEmpty;

  List<ShipmentStatusOption> get filteredOptions {
    if (_query.isEmpty) return _statusOptions;
    return _statusOptions
        .where((s) => s.label.toLowerCase().contains(_query))
        .toList();
  }

  void setQuery(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized == _query) return;
    _query = normalized;
    notifyListeners();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}
