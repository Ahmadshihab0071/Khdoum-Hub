import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// A place found on OpenStreetMap (Nominatim).
class AddressLookupResult {
  const AddressLookupResult({
    required this.latitude,
    required this.longitude,
    required this.formattedAddress,
    this.district,
    this.streetName,
    this.governorateCandidates = const [],
  });

  final double latitude;
  final double longitude;
  final String formattedAddress;
  final String? district;
  final String? streetName;

  /// Region names (state, county, city…) used to match a hub governorate.
  final List<String> governorateCandidates;

  factory AddressLookupResult.fromNominatim(Map<String, dynamic> json) {
    final address = json['address'] is Map ? Map<String, dynamic>.from(json['address'] as Map) : const <String, dynamic>{};
    String? read(List<String> keys) {
      for (final key in keys) {
        final value = address[key]?.toString().trim();
        if (value != null && value.isNotEmpty) return value;
      }
      return null;
    }

    return AddressLookupResult(
      latitude: double.tryParse(json['lat']?.toString() ?? '') ?? 0,
      longitude: double.tryParse(json['lon']?.toString() ?? '') ?? 0,
      formattedAddress: json['display_name']?.toString() ?? '',
      district: read(const ['suburb', 'neighbourhood', 'quarter', 'city_district', 'district', 'town', 'village', 'city']),
      streetName: read(const ['road', 'pedestrian', 'street']),
      governorateCandidates: [
        for (final key in const ['state', 'region', 'province', 'county', 'state_district', 'city', 'town'])
          if ((address[key]?.toString().trim() ?? '').isNotEmpty) address[key].toString().trim(),
      ],
    );
  }
}

/// OpenStreetMap (Nominatim) search and reverse geocoding.
/// Works on web, unlike the native `geocoding` package and Google Places.
class AddressLookupService {
  static const _host = 'nominatim.openstreetmap.org';

  /// Nominatim rejects the default Dart User-Agent (403). Browsers send their
  /// own and don't allow overriding it, so only set it off the web.
  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (!kIsWeb) 'User-Agent': 'KhdoumHubManagement/1.0',
      };

  Future<AddressLookupResult?> reverse(double latitude, double longitude) async {
    final uri = Uri.https(_host, '/reverse', {
      'format': 'jsonv2',
      'lat': '$latitude',
      'lon': '$longitude',
      'addressdetails': '1',
      'accept-language': 'en',
    });
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode != 200) return null;
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['error'] != null) return null;
    return AddressLookupResult.fromNominatim(decoded);
  }

  Future<List<AddressLookupResult>> search(String query) async {
    final text = query.trim();
    if (text.isEmpty) return const [];
    final uri = Uri.https(_host, '/search', {
      'format': 'jsonv2',
      'q': text,
      'limit': '6',
      'addressdetails': '1',
      'accept-language': 'en',
    });
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode != 200) return const [];
    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];
    return [
      for (final item in decoded)
        if (item is Map<String, dynamic>) AddressLookupResult.fromNominatim(item),
    ];
  }
}
