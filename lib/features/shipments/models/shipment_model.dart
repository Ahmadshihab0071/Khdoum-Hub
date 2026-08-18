import 'courier_model.dart';
export 'courier_model.dart';

String? _formatLocationParts(Map<String, dynamic> location) {
  final parts = <String>[
    _readString(location, const ['governorate']) ?? '',
    _readString(location, const ['district']) ?? '',
    _readString(location, const ['streetName', 'street']) ?? '',
    _readString(location, const ['buildingNumber', 'building']) ?? '',
    _readString(location, const ['closestLandmark']) ?? '',
  ].where((part) => part.isNotEmpty).toList();

  if (parts.isNotEmpty) {
    return parts.join(', ');
  }

  final lat = _readDouble(location, const ['latitude', 'lat']);
  final lng = _readDouble(location, const ['longitude', 'lng', 'lon']);
  if (lat != null && lng != null) {
    return '$lat, $lng';
  }

  return null;
}

class ShipmentLocation {
  const ShipmentLocation({
    required this.latitude,
    required this.longitude,
    this.address,
  });

  final double latitude;
  final double longitude;
  final String? address;

  factory ShipmentLocation.fromJson(Map<String, dynamic> json) {
    return ShipmentLocation(
      latitude: _readDouble(json, const ['latitude', 'lat']) ?? 0,
      longitude: _readDouble(json, const ['longitude', 'lng', 'lon']) ?? 0,
      address:
          _readString(json, const ['address', 'formattedAddress']) ??
          _formatLocationParts(json),
    );
  }
}

class StatusHistoryEntry {
  final String status;
  final DateTime timestamp;
  final String? note;
  final String? location;

  const StatusHistoryEntry({
    required this.status,
    required this.timestamp,
    this.note,
    this.location,
  });

  factory StatusHistoryEntry.fromJson(Map<String, dynamic> json) {
    return StatusHistoryEntry(
      status:
          _readTrackingStatusValue(json['status']) ??
          _readString(json, const [
            'statusKey',
            'key',
            'label',
            'name',
            'trackingStatus',
            'tracking_status',
            'shipmentStatus',
          ]) ??
          'unknown',
      timestamp:
          _readDateTime(json, const [
            'timestamp',
            'updatedAt',
            'createdAt',
            'date',
            'time',
            'lastTrackingAt',
          ]) ??
          DateTime.now(),
      note: _readString(json, const [
        'note',
        'description',
        'comment',
        'reason',
        'cancelReason',
      ]),
      location: _readString(json, const ['location', 'place', 'address']),
    );
  }
}

class ShipmentModel {
  final String trackingId;
  final String status;
  final String recipientName;
  final String destination;
  final DateTime lastUpdated;
  final String hubName;
  final ShipmentLocation? pickupLocation;
  final ShipmentLocation? dropOffLocation;
  final DateTime? pickupScheduledAt;
  final DateTime? dropOffScheduledAt;
  final String? pickupGovernorate;
  final String? dropOffGovernorate;
  final String? departureCountry;
  final String? arrivalCountry;
  final String? assignedCourierId;
  final CourierModel? assignedCourier;
  final List<StatusHistoryEntry> statusHistory;
  final List<dynamic> matchedHubs;

  const ShipmentModel({
    required this.trackingId,
    required this.status,
    required this.recipientName,
    required this.destination,
    required this.lastUpdated,
    required this.hubName,
    this.pickupLocation,
    this.dropOffLocation,
    this.pickupScheduledAt,
    this.dropOffScheduledAt,
    this.pickupGovernorate,
    this.dropOffGovernorate,
    this.departureCountry,
    this.arrivalCountry,
    this.assignedCourierId,
    this.assignedCourier,
    required this.statusHistory,
    this.matchedHubs = const [],
  });

  List<StatusHistoryEntry> get trackingStatuses => statusHistory;

  factory ShipmentModel.fromJson(Map<String, dynamic> json) {
    final assignedCourierJson = _readCourierJson(json);
    final assignedCourier = assignedCourierJson == null
        ? null
        : CourierModel.fromJson(assignedCourierJson);

    final pickUpDetails = _readDetailsMap(json, const [
      'pickUpDetails',
      'pickupDetails',
      'pick_up_details',
      'pickupLocation',
      'pickUpLocation',
    ]);
    final dropOffDetails = _readDetailsMap(json, const [
      'dropOffDetails',
      'dropoffDetails',
      'drop_off_details',
      'dropOffLocation',
      'dropoffLocation',
    ]);

    return ShipmentModel(
      trackingId:
          _readString(json, const [
            'trackingId',
            'tracking_id',
            'trackingNumber',
            'tracking_number',
          ]) ??
          '',
      status: _parseStatus(json),
      recipientName: _parseRecipientName(json) ?? 'Unknown recipient',
      destination: _parseDestination(json) ?? 'Unknown destination',
      lastUpdated:
          _readDateTime(json, const [
            'lastUpdated',
            'updatedAt',
            'updated_at',
            'last_updated',
          ]) ??
          DateTime.now(),
      hubName: _parseHubName(json) ?? 'Unknown hub',
      pickupLocation: _parseLocation(pickUpDetails),
      dropOffLocation: _parseLocation(dropOffDetails),
      pickupScheduledAt: _parseScheduledAt(pickUpDetails),
      dropOffScheduledAt: _parseScheduledAt(dropOffDetails),
      pickupGovernorate: _parseGovernorate(pickUpDetails),
      dropOffGovernorate: _parseGovernorate(dropOffDetails),
      departureCountry: _parseCountry(pickUpDetails),
      arrivalCountry: _parseCountry(dropOffDetails),
      assignedCourierId: _parseCourierId(json, assignedCourier),
      assignedCourier: assignedCourier,
      statusHistory: _parseTrackingStatuses(json),
      matchedHubs: _parseMatchedHubs(json['matchedHubs']),
    );
  }

  ShipmentModel copyWith({
    String? status,
    DateTime? lastUpdated,
    String? assignedCourierId,
    CourierModel? assignedCourier,
    List<StatusHistoryEntry>? statusHistory,
  }) {
    return ShipmentModel(
      trackingId: trackingId,
      status: status ?? this.status,
      recipientName: recipientName,
      destination: destination,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      hubName: hubName,
      pickupLocation: pickupLocation,
      dropOffLocation: dropOffLocation,
      pickupScheduledAt: pickupScheduledAt,
      dropOffScheduledAt: dropOffScheduledAt,
      pickupGovernorate: pickupGovernorate,
      dropOffGovernorate: dropOffGovernorate,
      departureCountry: departureCountry,
      arrivalCountry: arrivalCountry,
      assignedCourierId: assignedCourierId ?? this.assignedCourierId,
      assignedCourier: assignedCourier ?? this.assignedCourier,
      statusHistory: statusHistory ?? this.statusHistory,
      matchedHubs: matchedHubs,
    );
  }

  static Map<String, dynamic>? _readCourierJson(Map<String, dynamic> json) {
    final candidates = [
      json['assignedCourier'],
      json['courier'],
      json['courierId'],
    ];

    for (final candidate in candidates) {
      if (candidate is Map<String, dynamic>) {
        return candidate;
      }
    }
    return null;
  }

  static String? _parseCourierId(
    Map<String, dynamic> json,
    CourierModel? assignedCourier,
  ) {
    final direct = _readString(json, const [
      'assignedCourierId',
      'assigned_courier_id',
    ]);
    if (direct != null) {
      return direct;
    }

    final courierId = json['courierId'];
    if (courierId is String && courierId.isNotEmpty) {
      return courierId;
    }
    if (courierId is Map<String, dynamic>) {
      // Assignable id is userId — never Mongo `_id`.
      return _readString(courierId, const ['userId', 'courierId']);
    }

    return assignedCourier?.userId;
  }

  static String _parseStatus(Map<String, dynamic> json) {
    final statusDetails = json['statusDetails'];
    if (statusDetails is Map<String, dynamic>) {
      final label = _readString(statusDetails, const [
        'label',
        'displayName',
        'name',
      ]);
      if (label != null) {
        return label;
      }

      final key = _readString(statusDetails, const ['key', 'statusKey']);
      if (key != null) {
        return _formatStatusKey(key);
      }
    }

    final status = _readString(json, const [
      'status',
      'statusKey',
      'currentStatus',
    ]);
    if (status != null) {
      return _formatStatusKey(status);
    }

    return 'Unknown';
  }

  static String? _parseRecipientName(Map<String, dynamic> json) {
    final direct = _readString(json, const ['recipientName', 'recipient_name']);
    if (direct != null) {
      return direct;
    }

    for (final key in const ['recipientDetails', 'recipient', 'recipientId']) {
      final value = json[key];
      if (value is Map<String, dynamic>) {
        final name = _readPersonName(value);
        if (name != null) {
          return name;
        }
      }
    }

    return null;
  }

  static String? _parseDestination(Map<String, dynamic> json) {
    final direct = _readString(json, const [
      'destination',
      'deliveryAddress',
      'delivery_address',
      'address',
    ]);
    if (direct != null) {
      return direct;
    }

    for (final key in const [
      'dropOffDetails',
      'dropoffDetails',
      'drop_off_details',
    ]) {
      final details = json[key];
      if (details is Map<String, dynamic>) {
        final formatted = _formatLocationDestination(details);
        if (formatted != null) {
          return formatted;
        }
      }
    }

    return _readLocationAddress(json['dropOffDetails']);
  }

  static String? _parseHubName(Map<String, dynamic> json) {
    final direct = _readString(json, const ['hubName', 'hub_name']);
    if (direct != null) {
      return direct;
    }

    final hub = json['hub'];
    if (hub is Map<String, dynamic>) {
      final hubName = _readString(hub, const ['name', 'hubName']);
      if (hubName != null) {
        return hubName;
      }
    }

    final matchedHubs = json['matchedHubs'];
    if (matchedHubs is List) {
      for (final entry in matchedHubs) {
        if (entry is! Map<String, dynamic>) {
          continue;
        }

        final nestedHub = entry['hub'];
        if (nestedHub is Map<String, dynamic>) {
          final hubName = _readString(nestedHub, const ['name', 'hubName']);
          if (hubName != null) {
            return hubName;
          }
        }

        final entryName = _readString(entry, const ['name', 'hubName']);
        if (entryName != null) {
          return entryName;
        }
      }
    }

    for (final key in const [
      'pickUpDetails',
      'pickupDetails',
      'pick_up_details',
    ]) {
      final pickUp = json[key];
      if (pickUp is Map<String, dynamic>) {
        final hubInPickup = pickUp['hub'];
        if (hubInPickup is Map<String, dynamic>) {
          final hubName = _readString(hubInPickup, const ['name', 'hubName']);
          if (hubName != null) {
            return hubName;
          }
        }
      }
    }

    return null;
  }

  static Map<String, dynamic>? _readDetailsMap(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value is Map<String, dynamic>) {
        return value;
      }
    }
    return null;
  }

  static DateTime? _parseScheduledAt(Map<String, dynamic>? details) {
    if (details == null) {
      return null;
    }

    final direct = _readDateTime(details, const [
      'scheduledAt',
      'scheduledDateTime',
      'scheduledDate',
      'pickupDate',
      'dropOffDate',
      'dropoffDate',
      'dateTime',
      'date',
    ]);
    if (direct != null) {
      return direct;
    }

    final date = _readDateTime(details, const ['date']);
    final time = details['time'];
    if (date != null && time is String && time.isNotEmpty) {
      final parts = time.split(':');
      if (parts.length >= 2) {
        final hour = int.tryParse(parts[0]) ?? 0;
        final minute = int.tryParse(parts[1]) ?? 0;
        return DateTime(date.year, date.month, date.day, hour, minute);
      }
    }

    return null;
  }

  static String? _parseGovernorate(Map<String, dynamic>? details) {
    if (details == null) {
      return null;
    }

    final location = details['location'];
    if (location is Map<String, dynamic>) {
      return _readString(location, const ['governorate']);
    }

    return _readString(details, const ['governorate']);
  }

  static String? _parseCountry(Map<String, dynamic>? details) {
    if (details == null) {
      return null;
    }

    final location = details['location'];
    if (location is Map<String, dynamic>) {
      return _readString(location, const [
        'country',
        'departureCountry',
        'arrivalCountry',
      ]);
    }

    return _readString(details, const [
      'country',
      'departureCountry',
      'arrivalCountry',
    ]);
  }

  static ShipmentLocation? _parseLocation(dynamic details) {
    if (details is! Map<String, dynamic>) {
      return null;
    }

    final location = details['location'];
    if (location is Map<String, dynamic>) {
      return ShipmentLocation.fromJson(location);
    }

    final lat = _readDouble(details, const ['latitude', 'lat']);
    final lng = _readDouble(details, const ['longitude', 'lng', 'lon']);
    if (lat == null || lng == null) {
      return null;
    }

    return ShipmentLocation(
      latitude: lat,
      longitude: lng,
      address:
          _readString(details, const ['address']) ??
          _formatLocationParts(details),
    );
  }

  static String? _readLocationAddress(dynamic details) {
    if (details is! Map<String, dynamic>) {
      return null;
    }

    return _readString(details, const ['address']) ??
        _formatLocationDestination(details);
  }

  static String? _formatLocationDestination(Map<String, dynamic> details) {
    final address = _readString(details, const ['address']);
    if (address != null) {
      return address;
    }

    final location = details['location'];
    if (location is Map<String, dynamic>) {
      return _formatLocationParts(location);
    }

    return _formatLocationParts(details);
  }

  static List<dynamic> _parseMatchedHubs(dynamic value) {
    if (value is! List) {
      return const [];
    }
    return List<dynamic>.from(value);
  }

  static List<StatusHistoryEntry> _parseTrackingStatuses(
    Map<String, dynamic> json,
  ) {
    final history =
        json['trackingStatus'] ??
        json['trackingStatuses'] ??
        json['statusHistory'] ??
        json['status_history'] ??
        json['history'] ??
        json['timeline'] ??
        json['statusTimeline'];

    if (history is List && history.isNotEmpty) {
      final parsed = <StatusHistoryEntry>[];
      for (final item in history) {
        if (item is String && item.trim().isNotEmpty) {
          parsed.add(
            StatusHistoryEntry(
              status: item.trim(),
              timestamp:
                  _readDateTime(json, const ['updatedAt', 'createdAt']) ??
                  DateTime.now(),
            ),
          );
          continue;
        }
        if (item is Map<String, dynamic>) {
          parsed.add(StatusHistoryEntry.fromJson(item));
        }
      }
      if (parsed.isNotEmpty) {
        return parsed;
      }
    }

    final statusDetails = json['statusDetails'];
    if (statusDetails is Map<String, dynamic>) {
      final label =
          _readString(statusDetails, const ['label', 'displayName', 'name']) ??
          _readString(statusDetails, const ['key', 'statusKey']);
      if (label != null) {
        return [
          StatusHistoryEntry(
            status: _formatStatusKey(label),
            timestamp:
                _readDateTime(statusDetails, const ['lastTrackingAt']) ??
                _readDateTime(json, const ['updatedAt', 'createdAt']) ??
                DateTime.now(),
            note: _readString(statusDetails, const ['reason', 'description']),
          ),
        ];
      }
    }

    final status = _parseStatus(json);
    if (status != 'Unknown') {
      return [
        StatusHistoryEntry(
          status: status,
          timestamp:
              _readDateTime(json, const ['updatedAt', 'createdAt']) ??
              DateTime.now(),
        ),
      ];
    }

    return const [];
  }
}

String? _readPersonName(Map<String, dynamic> json) {
  final fullName = _readString(json, const ['name', 'fullName', 'displayName']);
  if (fullName != null) {
    return fullName;
  }

  final first = _readString(json, const ['firstName', 'first_name']) ?? '';
  final last = _readString(json, const ['lastName', 'last_name']) ?? '';
  final combined = '$first $last'.trim();
  return combined.isEmpty ? null : combined;
}

String? _readTrackingStatusValue(dynamic value) {
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  if (value is Map<String, dynamic>) {
    return _readString(value, const [
          'status',
          'name',
          'label',
          'title',
          'value',
        ]) ??
        _readTrackingStatusValue(value['status']);
  }
  return value?.toString().trim().isNotEmpty == true
      ? value.toString().trim()
      : null;
}

String _formatStatusKey(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return 'Unknown';
  }

  if (trimmed.contains(' ')) {
    return trimmed;
  }

  return trimmed
      .split('_')
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1)}';
      })
      .join(' ');
}

double? _readDouble(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) continue;
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }
  }
  return null;
}

String? _readString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) continue;
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return value.toString();
  }
  return null;
}

DateTime? _readDateTime(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) continue;

    if (value is DateTime) {
      return value;
    }

    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }

    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
  }
  return null;
}
