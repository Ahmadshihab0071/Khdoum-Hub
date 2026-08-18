import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/shelf_model.dart';
import '../services/shelf_service.dart';

class ShelvesProvider extends ChangeNotifier {
  ShelvesProvider({required ShelfService shelfService})
    : _shelfService = shelfService;

  final ShelfService _shelfService;

  final List<ShelfModel> _shelves = [];
  bool _isLoading = false;
  bool? _isActiveFilter;
  int _currentPage = 1;
  int _pageLimit = 20;
  bool _hasMore = true;
  String? _errorMessage;
  int _fetchGeneration = 0;
  ShelfModel? _lastCreatedShelf;

  List<ShelfModel> get shelves => List.unmodifiable(_shelves);

  bool get isLoading => _isLoading;
  bool? get isActiveFilter => _isActiveFilter;
  int get currentPage => _currentPage;
  int get pageLimit => _pageLimit;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  ShelfModel? get lastCreatedShelf => _lastCreatedShelf;
  int get allCount => _shelves.length;
  int get activeCount => _shelves.where((shelf) => shelf.isActive).length;
  int get inactiveCount => _shelves.where((shelf) => !shelf.isActive).length;

  ShelfModel? getShelfById(String shelfId) {
    for (final shelf in _shelves) {
      if (shelf.shelfId == shelfId) {
        return shelf;
      }
    }
    return null;
  }

  Future<void> fetchShelves(String hubId, {bool refresh = false}) async {
    if (hubId.isEmpty) {
      _errorMessage = 'No hub selected.';
      notifyListeners();
      return;
    }

    if (_isLoading && !refresh) {
      return;
    }
    if (!refresh && !_hasMore) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
    }
    final fetchGeneration = ++_fetchGeneration;
    notifyListeners();

    try {
      final pageToFetch = refresh ? 1 : _currentPage;
      final result = await _shelfService.getShelves(
        hubId,
        page: pageToFetch,
        limit: _pageLimit,
        isActive: _isActiveFilter,
      );

      if (fetchGeneration != _fetchGeneration) {
        return;
      }

      if (refresh) {
        _shelves
          ..clear()
          ..addAll(result.items);
      } else {
        _shelves.addAll(result.items);
      }

      _currentPage = result.page + 1;
      _pageLimit = result.limit;
      _hasMore = result.hasMore;
    } on ApiException catch (error) {
      if (fetchGeneration != _fetchGeneration) {
        return;
      }
      _errorMessage = error.message;
    } catch (_) {
      if (fetchGeneration != _fetchGeneration) {
        return;
      }
      _errorMessage = 'Unable to load shelves.';
    } finally {
      if (fetchGeneration == _fetchGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> setIsActiveFilter(String hubId, bool? value) async {
    if (_isActiveFilter == value) {
      return;
    }
    _isActiveFilter = value;
    await fetchShelves(hubId, refresh: true);
  }

  Future<bool> createShelf(String hubId, ShelfModel shelf) async {
    _errorMessage = null;
    _lastCreatedShelf = null;
    notifyListeners();

    try {
      final created = await _shelfService.createShelf(hubId, shelf);
      _lastCreatedShelf = created;
      if (_isActiveFilter == null || created.isActive == _isActiveFilter) {
        _shelves.insert(0, created);
      }
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Unable to create shelf.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateShelf(
    String hubId,
    String shelfId,
    ShelfModel shelf,
  ) async {
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _shelfService.updateShelf(hubId, shelfId, shelf);
      if (_isActiveFilter != null && updated.isActive != _isActiveFilter) {
        _shelves.removeWhere((item) => item.shelfId == shelfId);
      } else {
        final index = _shelves.indexWhere((item) => item.shelfId == shelfId);
        if (index != -1) {
          _shelves[index] = updated;
        } else {
          _shelves.insert(0, updated);
        }
      }
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Unable to update shelf.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteShelf(String hubId, String shelfId) async {
    _errorMessage = null;
    notifyListeners();

    try {
      await _shelfService.deleteShelf(hubId, shelfId);
      _shelves.removeWhere((item) => item.shelfId == shelfId);
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Unable to delete shelf.';
      notifyListeners();
      return false;
    }
  }

  bool isShelfLocationUnique({
    required String rackNumber,
    required String rowNumber,
    String? levelNumber,
    String? excludeShelfId,
  }) {
    final rack = rackNumber.trim();
    final row = rowNumber.trim();
    final level = _normalizedLevel(levelNumber);

    for (final shelf in _shelves) {
      if (excludeShelfId != null && shelf.shelfId == excludeShelfId) {
        continue;
      }
      if (shelf.rackNumber.trim() == rack &&
          shelf.rowNumber.trim() == row &&
          _normalizedLevel(shelf.levelNumber) == level) {
        return false;
      }
    }
    return true;
  }

  void clear() {
    _shelves.clear();
    _isLoading = false;
    _isActiveFilter = null;
    _currentPage = 1;
    _pageLimit = 20;
    _hasMore = true;
    _errorMessage = null;
    _lastCreatedShelf = null;
    _fetchGeneration++;
    notifyListeners();
  }

  String? _normalizedLevel(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}
