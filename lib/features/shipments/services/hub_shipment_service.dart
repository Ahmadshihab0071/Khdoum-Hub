import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../models/shipment_model.dart';
import '../models/shipment_status_option.dart';

class HubShipmentService {
  HubShipmentService(this._apiClient);

  final ApiClient _apiClient;

  static void _printCouriersResponse(dynamic response, List<dynamic> items) {
    final formattedResponse = const JsonEncoder.withIndent('  ').convert(response);
    final formattedItems = const JsonEncoder.withIndent('  ').convert(items);

    debugPrint('GET /hub-user/couriers — full API response:\n$formattedResponse');
    debugPrint(
      'GET /hub-user/couriers — extracted courier items (${items.length}):\n$formattedItems',
    );
  }

  Future<List<GovernorateModel>> getGovernorates() async {
    final response = await _apiClient.get('/governorates');
    final items = _extractList(
      response,
      listKeys: const ['governorates', 'data', 'results', 'items'],
    );
    return items
        .whereType<Map>()
        .map((item) => GovernorateModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<ShipmentStatusOption>> getShipmentStatuses() async {
    final response = await _apiClient.get('/hub-user/shipment-statuses');
    return _parseStatusOptions(response);
  }

  Future<List<CourierModel>> getCouriers({String? search, int? limit}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.isNotEmpty) {
      queryParameters['search'] = search;
    }
    if (limit != null) {
      queryParameters['limit'] = limit.toString();
    }

    final response = await _apiClient.get(
      '/hub-user/couriers',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );

    final items = _extractList(
      response,
      listKeys: const ['couriers', 'data', 'results'],
    );

    _printCouriersResponse(response, items);

    return items
        .whereType<Map>()
        .map((item) => CourierModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<ShipmentModel>> getHubShipments({
    String? routeType,
    String? status,
    int? page,
    int? limit,
  }) async {
    final queryParameters = <String, String>{};
    if (routeType != null) {
      queryParameters['routeType'] = routeType;
    }
    if (status != null) {
      queryParameters['status'] = status;
    }
    if (page != null) {
      queryParameters['page'] = page.toString();
    }
    if (limit != null) {
      queryParameters['limit'] = limit.toString();
    }

    final response = await _apiClient.get(
      '/hub-user/shipments',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final items = _extractList(
      response,
      listKeys: const ['shipments', 'data', 'results'],
    );
    return items
        .whereType<Map<String, dynamic>>()
        .map(ShipmentModel.fromJson)
        .toList();
  }

  Future<ShipmentModel> getShipmentDetail(String trackingId) async {
    final encodedTrackingId = encodePathSegment(trackingId);

    // Same as Seller: list/detail payloads are sparse (current status only).
    // Full past + current statuses come from details-with-history.
    try {
      final response = await _apiClient.get(
        '/hub-user/shipments/$encodedTrackingId/details-with-history',
      );
      return ShipmentModel.fromJson(_mapShipmentDetailsWithHistory(response));
    } on ApiException catch (error) {
      if (error.statusCode != 404) rethrow;
    }

    try {
      final response = await _apiClient.get(
        '/shipment/$encodedTrackingId/details-with-history',
      );
      return ShipmentModel.fromJson(_mapShipmentDetailsWithHistory(response));
    } on ApiException catch (error) {
      if (error.statusCode != 404) rethrow;
    }

    final response = await _apiClient.get(
      '/hub-user/shipments/$encodedTrackingId',
    );
    return ShipmentModel.fromJson(
      _mapShipmentDetailsWithHistory(response),
    );
  }

  /// Prefer the richest history list across root + nested shipment payloads
  /// (Seller `getShipmentDetailsWithHistory` pattern).
  Map<String, dynamic> _mapShipmentDetailsWithHistory(dynamic response) {
    if (response is! Map) {
      throw const FormatException(
        'Expected a JSON object in shipment detail response',
      );
    }

    final root = Map<String, dynamic>.from(response);
    dynamic shipmentJson = root['shipment'] ?? root['data'] ?? root;
    if (shipmentJson is Map &&
        shipmentJson['trackingId'] == null &&
        shipmentJson['shipmentId'] == null &&
        shipmentJson['shipment'] is Map) {
      shipmentJson = shipmentJson['shipment'];
    }
    if (shipmentJson is! Map) {
      throw const FormatException(
        'Expected a shipment object in detail response',
      );
    }

    final map = Map<String, dynamic>.from(shipmentJson);
    if (root['data'] is Map) {
      final data = Map<String, dynamic>.from(root['data'] as Map);
      if (data['shipment'] is Map) {
        final inner = Map<String, dynamic>.from(data['shipment'] as Map);
        for (final entry in inner.entries) {
          map.putIfAbsent(entry.key, () => entry.value);
        }
      }
    }

    final candidates = <dynamic>[
      root['trackingHistory'],
      root['trackingStatus'],
      root['statusHistory'],
      root['history'],
      map['trackingHistory'],
      map['trackingStatus'],
      map['statusHistory'],
      map['trackingStatuses'],
      map['tracking_status'],
      map['history'],
      map['timeline'],
      map['statusTimeline'],
    ];
    dynamic richest;
    var richestLen = 0;
    for (final candidate in candidates) {
      if (candidate is List && candidate.length > richestLen) {
        richest = candidate;
        richestLen = candidate.length;
      }
    }
    if (richest != null) {
      map['trackingStatus'] = richest;
    }

    return map;
  }

  /// [allowOutstandingBalance] exempts this one shipment from the courier's
  /// balance limit. It is only sent when true, as a real boolean.
  Future<void> assignCourier(
    String trackingId,
    String courierId, {
    bool allowOutstandingBalance = false,
  }) async {
    final encodedTrackingId = encodePathSegment(trackingId);
    await _apiClient.patch(
      '/hub-user/shipments/$encodedTrackingId/assign-courier',
      body: {
        'courierId': courierId,
        if (allowOutstandingBalance) 'allowOutstandingBalance': true,
      },
    );
  }

  Future<void> updateShipmentStatus(
    String trackingId, {
    String? statusKey,
    String? actionKey,
    String? reason,
    Map<String, dynamic>? variables,
  }) async {
    final hasStatusKey = statusKey != null && statusKey.isNotEmpty;
    final hasActionKey = actionKey != null && actionKey.isNotEmpty;
    if (hasStatusKey == hasActionKey) {
      throw ArgumentError(
        'Exactly one of statusKey or actionKey must be provided.',
      );
    }

    final encodedTrackingId = encodePathSegment(trackingId);
    final body = <String, dynamic>{
      if (hasStatusKey) 'statusKey': statusKey else 'actionKey': actionKey,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      if (variables != null && variables.isNotEmpty) 'variables': variables,
    };
    await _apiClient.patch(
      '/hub-user/shipments/$encodedTrackingId/update-status',
      body: body,
    );
  }

  List<ShipmentStatusOption> _parseStatusOptions(dynamic response) {
    final items = _extractList(
      response,
      listKeys: const ['statuses', 'statusDefinitions', 'data', 'results'],
    );

    return items.map((item) {
      if (item is String && item.isNotEmpty) {
        return ShipmentStatusOption(statusKey: item, label: item);
      }
      if (item is Map<String, dynamic>) {
        return ShipmentStatusOption.fromJson(item);
      }
      return ShipmentStatusOption(statusKey: item.toString(), label: item.toString());
    }).toList();
  }

  List<dynamic> _extractList(dynamic response, {required List<String> listKeys}) {
    if (response is List) {
      return response;
    }

    if (response is Map<String, dynamic>) {
      for (final key in listKeys) {
        final value = response[key];
        if (value is List) {
          return value;
        }
      }

      final nested = response['data'];
      if (nested is Map<String, dynamic>) {
        for (final key in listKeys) {
          final value = nested[key];
          if (value is List) {
            return value;
          }
        }
      }
      if (nested is List) {
        return nested;
      }
    }

    return const [];
  }
}
