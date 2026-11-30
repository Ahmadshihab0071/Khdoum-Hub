import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/hub_storage.dart';
import '../../../core/network/token_storage.dart';
import '../models/hub_access_model.dart';
import '../models/hub_user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthService authService,
    required TokenStorage tokenStorage,
    required HubStorage hubStorage,
    this.onAuthenticated,
    this.onLoggedOut,
  })  : _authService = authService,
        _tokenStorage = tokenStorage,
        _hubStorage = hubStorage;

  static const _logName = 'AuthProvider';

  final AuthService _authService;
  final TokenStorage _tokenStorage;
  final HubStorage _hubStorage;

  /// Called after a successful sign-in or restored session with a selected hub.
  /// Wire [HubShipmentProvider.setHubId] here from main.dart.
  final VoidCallback? onAuthenticated;

  /// Called after logout so shipment state can be cleared.
  final VoidCallback? onLoggedOut;

  bool _isLoading = false;
  bool _isLoggedIn = false;
  String? _errorMessage;
  HubUserModel? _hubUser;
  List<HubAccessModel> _hubs = [];
  String? _selectedHubId;

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  String? get errorMessage => _errorMessage;
  HubUserModel? get hubUser => _hubUser;
  List<HubAccessModel> get hubs => List.unmodifiable(_hubs);
  String? get selectedHubId => _selectedHubId;

  /// Hub id for hub-scoped API paths. Prefers the nested hub `_id` when present.
  String? get selectedHubApiId {
    final selected = _selectedHubId;
    if (selected == null || selected.isEmpty) {
      return null;
    }
    for (final access in _hubs) {
      if (access.hubId == selected || access.hub.hubId == selected) {
        return access.hub.apiId;
      }
    }
    return selected;
  }

  /// The selected hub's Hub ID (`hubId`, never `_id`). Used on shelf labels.
  String? get selectedHubHubId {
    final selected = _selectedHubId;
    if (selected == null || selected.isEmpty) {
      return null;
    }
    for (final access in _hubs) {
      if (access.hubId == selected || access.hub.hubId == selected) {
        return access.hub.hubId;
      }
    }
    return selected;
  }

  String get selectedHubName {
    final selected = _selectedHubId;
    if (selected == null || selected.isEmpty) {
      return '';
    }
    for (final access in _hubs) {
      if (access.hubId == selected || access.hub.hubId == selected) {
        final name = access.hub.name.trim();
        if (name.isNotEmpty) {
          return name;
        }
      }
    }
    return '';
  }

  Future<void> tryAutoLogin() async {
    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      return;
    }

    _hubUser = await _hubStorage.getHubUser();
    _hubs = await _hubStorage.getHubs();
    _selectedHubId = await _hubStorage.getSelectedHubId();

    if (_selectedHubId == null && _hubs.isNotEmpty) {
      _selectedHubId = _hubs.first.hubId;
      await _hubStorage.saveSelectedHubId(_selectedHubId!);
      developer.log(
        'Auto-selected hub $_selectedHubId from stored session',
        name: _logName,
      );
    }

    if (_selectedHubId == null) {
      developer.log(
        'Session restored but no hub selected (${_hubs.length} hubs available)',
        name: _logName,
      );
      return;
    }

    _isLoggedIn = true;
    developer.log(
      'Auto-login restored session for hub $_selectedHubId',
      name: _logName,
    );
    notifyListeners();
  }

  Future<void> login(String phone, String pin) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.signIn(phone, pin);
      developer.log(
        'Sign-in response received (${response.hubs.length} hubs)',
        name: _logName,
      );

      final activeHubs =
          response.hubs.where((hub) => hub.accessIsActive).toList();

      if (activeHubs.isEmpty) {
        developer.log(
          'Sign-in rejected: no active hub access in response',
          name: _logName,
          level: 900,
        );
        _errorMessage = 'No active hub access found for this account.';
        _isLoggedIn = false;
        return;
      }

      final selectedHub = activeHubs.length == 1
          ? activeHubs.first
          : activeHubs.first;

      if (activeHubs.length > 1) {
        // TODO: Multi-hub user — redirect to hub-selection screen once built.
        developer.log(
          'Multiple hubs found; auto-selecting first until hub picker exists',
          name: _logName,
        );
      }

      final selectedHubId = selectedHub.hubId;

      await _tokenStorage.saveToken(response.token);
      await _hubStorage.saveHubUser(response.hubUser);
      await _hubStorage.saveHubs(activeHubs);
      await _hubStorage.saveSelectedHubId(selectedHubId);

      _hubUser = response.hubUser;
      _hubs = activeHubs;
      _selectedHubId = selectedHubId;
      _isLoggedIn = true;

      developer.log(
        'Login complete; selected hub $selectedHubId',
        name: _logName,
      );
      onAuthenticated?.call();
    } on ApiException catch (error) {
      developer.log(
        'Sign-in failed: ${error.message}',
        name: _logName,
        level: 900,
      );
      _errorMessage = error.message;
      _isLoggedIn = false;
    } catch (error, stackTrace) {
      developer.log(
        'Sign-in failed while processing response: $error',
        name: _logName,
        error: error,
        stackTrace: stackTrace,
        level: 1000,
      );
      _errorMessage = 'Unable to sign in. Please try again.';
      _isLoggedIn = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
    await _hubStorage.clearAll();
    _isLoading = false;
    _isLoggedIn = false;
    _errorMessage = null;
    _hubUser = null;
    _hubs = [];
    _selectedHubId = null;
    onLoggedOut?.call();
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }
}
