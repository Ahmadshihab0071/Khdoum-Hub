import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../models/paginated_result.dart';
import '../models/shelf_model.dart';

class ShelfService {
  ShelfService(this._apiClient);

  final ApiClient _apiClient;

  static void _printJson(String label, dynamic value) {
    debugPrint('$label\n${_formatJson(value)}');
  }

  static String _formatJson(dynamic value) {
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  Future<ShelfModel> createShelf(String hubId, ShelfModel shelf) async {
    final encodedHubId = encodePathSegment(hubId);
    final response = await _apiClient.post(
      '/hub-user/hubs/$encodedHubId/shelves',
      body: shelf.toJson(),
    );
    _printJson(
      'POST /hub-user/hubs/$hubId/shelves — full API response:',
      response,
    );
    final map = _extractMap(response, objectKeys: const ['shelf', 'data']);
    return ShelfModel.fromJson(map);
  }

  Future<PaginatedResult<ShelfModel>> getShelves(
    String hubId, {
    int page = 1,
    int limit = 20,
    bool? isActive,
  }) async {
    final encodedHubId = encodePathSegment(hubId);
    final queryParameters = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (isActive != null) {
      queryParameters['isActive'] = isActive.toString();
    }

    final token = await _apiClient.getToken();
    debugPrint(
      'GET /hub-user/hubs/$hubId/shelves — request '
      '(page=$page, limit=$limit, isActive=$isActive)',
    );
    debugPrint(
      'GET /hub-user/hubs/$hubId/shelves — token sent to backend: $token',
    );

    final response = await _apiClient.get(
      '/hub-user/hubs/$encodedHubId/shelves',
      queryParameters: queryParameters,
    );

    _printJson(
      'GET /hub-user/hubs/$hubId/shelves — full API response:',
      response,
    );

    final result = _parsePaginated(response, page: page, limit: limit);
    _printJson(
      'GET /hub-user/hubs/$hubId/shelves — extracted shelves (${result.items.length}):',
      result.items.map((shelf) => shelf.toJson()).toList(),
    );
    return result;
  }

  Future<ShelfModel> updateShelf(
    String hubId,
    String shelfId,
    ShelfModel shelf,
  ) async {
    final encodedHubId = encodePathSegment(hubId);
    final encodedShelfId = encodePathSegment(shelfId);
    final response = await _apiClient.put(
      '/hub-user/hubs/$encodedHubId/shelves/$encodedShelfId',
      body: shelf.toJson(),
    );
    _printJson(
      'PUT /hub-user/hubs/$hubId/shelves/$shelfId — full API response:',
      response,
    );
    final map = _extractMap(response, objectKeys: const ['shelf', 'data']);
    return ShelfModel.fromJson(map);
  }

  Future<void> deleteShelf(String hubId, String shelfId) async {
    final encodedHubId = encodePathSegment(hubId);
    final encodedShelfId = encodePathSegment(shelfId);
    await _apiClient.delete(
      '/hub-user/hubs/$encodedHubId/shelves/$encodedShelfId',
    );
  }

  PaginatedResult<ShelfModel> _parsePaginated(
    dynamic response, {
    required int page,
    required int limit,
  }) {
    final items = _extractList(
      response,
      listKeys: const ['shelves', 'data', 'results', 'items'],
    );
    final shelves = items
        .whereType<Map>()
        .map((item) => ShelfModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    final pagination = _extractPagination(response);
    final resolvedPage = pagination['page'] as int? ?? page;
    final resolvedLimit = pagination['limit'] as int? ?? limit;
    final total = pagination['total'] as int?;
    final hasMore =
        pagination['hasMore'] as bool? ??
        (total != null
            ? resolvedPage * resolvedLimit < total
            : shelves.length >= resolvedLimit);

    return PaginatedResult(
      items: shelves,
      page: resolvedPage,
      limit: resolvedLimit,
      hasMore: hasMore,
      total: total,
    );
  }

  Map<String, dynamic> _extractPagination(dynamic response) {
    if (response is! Map<String, dynamic>) {
      return const {};
    }

    final candidates = [
      response,
      if (response['pagination'] is Map<String, dynamic>)
        response['pagination'] as Map<String, dynamic>,
      if (response['meta'] is Map<String, dynamic>)
        response['meta'] as Map<String, dynamic>,
      if (response['data'] is Map<String, dynamic>)
        response['data'] as Map<String, dynamic>,
    ];

    int? page;
    int? limit;
    int? total;
    bool? hasMore;

    for (final candidate in candidates) {
      page ??= _readInt(candidate, const ['page', 'currentPage']);
      limit ??= _readInt(candidate, const ['limit', 'pageSize', 'perPage']);
      total ??= _readInt(candidate, const ['total', 'totalCount', 'count']);
      hasMore ??= _readBool(candidate, const ['hasMore', 'has_more']);

      final nestedPagination = candidate['pagination'];
      if (nestedPagination is Map<String, dynamic>) {
        page ??= _readInt(nestedPagination, const ['page', 'currentPage']);
        limit ??= _readInt(nestedPagination, const [
          'limit',
          'pageSize',
          'perPage',
        ]);
        total ??= _readInt(nestedPagination, const [
          'total',
          'totalCount',
          'count',
        ]);
        hasMore ??= _readBool(nestedPagination, const ['hasMore', 'has_more']);
      }
    }

    return {
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (total != null) 'total': total,
      if (hasMore != null) 'hasMore': hasMore,
    };
  }

  List<dynamic> _extractList(
    dynamic response, {
    required List<String> listKeys,
  }) {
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

    throw const FormatException('Expected a JSON object in shelf response');
  }

  int? _readInt(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is int) {
        return value;
      }
      if (value is num) {
        return value.toInt();
      }
      if (value is String) {
        return int.tryParse(value);
      }
    }
    return null;
  }

  bool? _readBool(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is bool) {
        return value;
      }
      if (value is String) {
        final normalized = value.toLowerCase();
        if (normalized == 'true') return true;
        if (normalized == 'false') return false;
      }
    }
    return null;
  }
}
