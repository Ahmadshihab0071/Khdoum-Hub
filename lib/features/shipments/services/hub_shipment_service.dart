import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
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
    final response = await _apiClient.get(
      '/hub-user/shipments/$encodedTrackingId',
    );
    final map = _extractMap(response, objectKeys: const ['shipment', 'data']);
    return ShipmentModel.fromJson(map);
  }

  Future<void> assignCourier(String trackingId, String courierId) async {
    final encodedTrackingId = encodePathSegment(trackingId);
    await _apiClient.patch(
      '/hub-user/shipments/$encodedTrackingId/assign-courier',
      body: {'courierId': courierId},
    );
  }

  Future<void> updateShipmentStatus(
    String trackingId, {
    String? statusKey,
    String? actionKey,
  }) async {
    final hasStatusKey = statusKey != null && statusKey.isNotEmpty;
    final hasActionKey = actionKey != null && actionKey.isNotEmpty;
    if (hasStatusKey == hasActionKey) {
      throw ArgumentError(
        'Exactly one of statusKey or actionKey must be provided.',
      );
    }

    final encodedTrackingId = encodePathSegment(trackingId);
    final body = hasStatusKey
        ? {'statusKey': statusKey}
        : {'actionKey': actionKey};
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

  Map<String, dynamic> _extractMap(
    dynamic response, {
    required List<String> objectKeys,
  }) {
    if (response is Map<String, dynamic>) {
      for (final key in objectKeys) {
        final value = response[key];
        if (value is Map<String, dynamic>) {
          return value;
        }
      }

      final nested = response['data'];
      if (nested is Map<String, dynamic>) {
        for (final key in objectKeys) {
          final value = nested[key];
          if (value is Map<String, dynamic>) {
            return value;
          }
        }
        return nested;
      }

      return response;
    }

    throw const FormatException('Expected a JSON object in shipment detail response');
  }
}
