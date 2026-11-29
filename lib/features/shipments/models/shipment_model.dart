import 'courier_model.dart';
import 'seller_model.dart';

export 'courier_model.dart';
export 'governorate_model.dart';
export 'seller_model.dart';

String? _formatLocationParts(Map<String, dynamic> location) {
  final parts = <String>[
    _readGovernorateValue(location, const ['governorate', 'governorateName']) ?? '',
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
  const ShipmentLocation({required this.latitude, required this.longitude, this.address, this.governorate, this.governorateId});

  final double latitude;
  final double longitude;
  final String? address;
  final String? governorate;
  final String? governorateId;

  factory ShipmentLocation.fromJson(Map<String, dynamic> json) {
    return ShipmentLocation(
      latitude: _readDouble(json, const ['latitude', 'lat']) ?? 0,
      longitude: _readDouble(json, const ['longitude', 'lng', 'lon']) ?? 0,
      address: _readString(json, const ['address', 'formattedAddress']) ?? _formatLocationParts(json),
      governorate: _readGovernorateValue(json, const ['governorate', 'governorateName']),
      governorateId: _readGovernorateId(json),
    );
  }

  ShipmentLocation copyWith({
    double? latitude,
    double? longitude,
    String? address,
    String? governorate,
    String? governorateId,
  }) {
    return ShipmentLocation(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      governorate: governorate ?? this.governorate,
      governorateId: governorateId ?? this.governorateId,
    );
  }
}

class StatusHistoryEntry {
  final String status;
  final DateTime timestamp;
  final String? note;
  final String? location;

  const StatusHistoryEntry({required this.status, required this.timestamp, this.note, this.location});

  factory StatusHistoryEntry.fromJson(Map<String, dynamic> json) {
    return StatusHistoryEntry(
      status:
          _readTrackingStatusValue(json['status']) ??
          _readString(json, const ['statusKey', 'key', 'label', 'name', 'trackingStatus', 'tracking_status', 'shipmentStatus']) ??
          'unknown',
      timestamp:
          _readDateTime(json, const [
            'occurredAt',
            'occurred_at',
            'timestamp',
            'updatedAt',
            'createdAt',
            'date',
            'time',
            'lastTrackingAt',
            'last_tracking_at',
          ]) ??
          DateTime.now(),
      note: _readString(json, const ['note', 'description', 'comment', 'reason', 'cancelReason']),
      location: _readString(json, const ['location', 'place', 'address']),
    );
  }
}

class ShipmentModel {
  final String trackingId;
  final String status;
  final String recipientName;
  final String? recipientPhone;
  final String sellerName;
  final String? sellerPhone;
  final String? sellerBusinessName;
  final SellerModel? seller;
  final String destination;
  final DateTime lastUpdated;
  final String hubName;
  final ShipmentLocation? pickupLocation;
  final ShipmentLocation? dropOffLocation;
  final DateTime? pickupScheduledAt;
  final DateTime? dropOffScheduledAt;
  final String? pickupGovernorate;
  final String? dropOffGovernorate;
  final String? pickupGovernorateId;
  final String? dropOffGovernorateId;
  final String? routeType;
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
    this.recipientPhone,
    required this.sellerName,
    this.sellerPhone,
    this.sellerBusinessName,
    this.seller,
    required this.destination,
    required this.lastUpdated,
    required this.hubName,
    this.pickupLocation,
    this.dropOffLocation,
    this.pickupScheduledAt,
    this.dropOffScheduledAt,
    this.pickupGovernorate,
    this.dropOffGovernorate,
    this.pickupGovernorateId,
    this.dropOffGovernorateId,
    this.routeType,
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
    final assignedCourier = assignedCourierJson == null ? null : CourierModel.fromJson(assignedCourierJson);

    final sellerJson = _readSellerJson(json);
    final seller = sellerJson == null ? null : SellerModel.fromJson(sellerJson);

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
    final pickupLocation = _parseLocation(pickUpDetails);
    final dropOffLocation = _parseLocation(dropOffDetails);

    return ShipmentModel(
      trackingId: _readString(json, const ['trackingId', 'tracking_id', 'trackingNumber', 'tracking_number']) ?? '',
      status: _parseStatus(json),
      recipientName: _parseRecipientName(json) ?? 'Unknown recipient',
      recipientPhone: _parseShipmentRecipientPhone(json),
      sellerName: _parseSellerName(json, seller) ?? 'Unknown seller',
      sellerPhone: _parseShipmentSellerPhone(json, seller),
      sellerBusinessName: _parseSellerBusinessName(json, seller),
      seller: seller,
      destination: _parseDestination(json) ?? 'Unknown destination',
      lastUpdated: _readDateTime(json, const ['lastUpdated', 'updatedAt', 'updated_at', 'last_updated']) ?? DateTime.now(),
      hubName: _parseHubName(json) ?? 'Unknown hub',
      pickupLocation: pickupLocation,
      dropOffLocation: dropOffLocation,
      pickupScheduledAt: _parseScheduledAt(pickUpDetails),
      dropOffScheduledAt: _parseScheduledAt(dropOffDetails),
      pickupGovernorate:
          _parseGovernorate(pickUpDetails) ??
          pickupLocation?.governorate ??
          _readGovernorateValue(json, const ['pickupGovernorate', 'pickup_governorate']),
      dropOffGovernorate:
          _parseGovernorate(dropOffDetails) ??
          dropOffLocation?.governorate ??
          _readGovernorateValue(json, const ['dropOffGovernorate', 'dropoffGovernorate', 'drop_off_governorate']),
      pickupGovernorateId:
          _parseGovernorateId(pickUpDetails) ??
          pickupLocation?.governorateId ??
          _readIdString(json, const ['pickupGovernorateId', 'pickup_governorate_id']) ??
          _findRootGovernorateId(json, 'pickup'),
      dropOffGovernorateId:
          _parseGovernorateId(dropOffDetails) ??
          dropOffLocation?.governorateId ??
          _readIdString(json, const ['dropOffGovernorateId', 'dropoffGovernorateId', 'drop_off_governorate_id']) ??
          _findRootGovernorateId(json, 'dropoff'),
      routeType: _parseRouteType(json),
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
    SellerModel? seller,
    String? sellerBusinessName,
    String? sellerName,
    String? sellerPhone,
    String? destination,
    String? hubName,
    ShipmentLocation? pickupLocation,
    ShipmentLocation? dropOffLocation,
    DateTime? pickupScheduledAt,
    DateTime? dropOffScheduledAt,
    String? pickupGovernorate,
    String? dropOffGovernorate,
    String? pickupGovernorateId,
    String? dropOffGovernorateId,
    String? routeType,
    String? departureCountry,
    String? arrivalCountry,
    List<StatusHistoryEntry>? statusHistory,
    List<dynamic>? matchedHubs,
  }) {
    return ShipmentModel(
      trackingId: trackingId,
      status: status ?? this.status,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      sellerName: sellerName ?? this.sellerName,
      sellerPhone: sellerPhone ?? this.sellerPhone,
      sellerBusinessName: sellerBusinessName ?? this.sellerBusinessName,
      seller: seller ?? this.seller,
      destination: destination ?? this.destination,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      hubName: hubName ?? this.hubName,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      dropOffLocation: dropOffLocation ?? this.dropOffLocation,
      pickupScheduledAt: pickupScheduledAt ?? this.pickupScheduledAt,
      dropOffScheduledAt: dropOffScheduledAt ?? this.dropOffScheduledAt,
      pickupGovernorate: pickupGovernorate ?? this.pickupGovernorate,
      dropOffGovernorate: dropOffGovernorate ?? this.dropOffGovernorate,
      pickupGovernorateId: pickupGovernorateId ?? this.pickupGovernorateId,
      dropOffGovernorateId: dropOffGovernorateId ?? this.dropOffGovernorateId,
      routeType: routeType ?? this.routeType,
      departureCountry: departureCountry ?? this.departureCountry,
      arrivalCountry: arrivalCountry ?? this.arrivalCountry,
      assignedCourierId: assignedCourierId ?? this.assignedCourierId,
      assignedCourier: assignedCourier ?? this.assignedCourier,
      statusHistory: statusHistory ?? this.statusHistory,
      matchedHubs: matchedHubs ?? this.matchedHubs,
    );
  }

  /// Returns a copy of the shipment where any matching governorate IDs are
  /// resolved to their human-readable governorate names.
  ShipmentModel withResolvedGovernorates(Map<String, String> governoratesMap) {
    if (governoratesMap.isEmpty) return this;

    // The API sometimes puts the ID inside the "governorate" text field,
    // so the text value is also tried as an ID.
    final pickupName = _findGovernorateName(governoratesMap, [
      pickupGovernorateId,
      pickupLocation?.governorateId,
      pickupGovernorate,
      pickupLocation?.governorate,
    ]);
    final dropOffName = _findGovernorateName(governoratesMap, [
      dropOffGovernorateId,
      dropOffLocation?.governorateId,
      dropOffGovernorate,
      dropOffLocation?.governorate,
    ]);

    final resolvedPickup = pickupName ?? pickupGovernorate;
    final resolvedDropOff = dropOffName ?? dropOffGovernorate;

    final updatedPickupLocation = pickupLocation?.copyWith(
      governorate: pickupName ?? pickupLocation?.governorate ?? resolvedPickup,
      address: _swapLeadingGovernorate(
        pickupLocation?.address,
        pickupLocation?.governorate ?? pickupGovernorate,
        pickupName,
      ),
    );

    final updatedDropOffLocation = dropOffLocation?.copyWith(
      governorate: dropOffName ?? dropOffLocation?.governorate ?? resolvedDropOff,
      address: _swapLeadingGovernorate(
        dropOffLocation?.address,
        dropOffLocation?.governorate ?? dropOffGovernorate,
        dropOffName,
      ),
    );

    return copyWith(
      pickupGovernorate: resolvedPickup,
      dropOffGovernorate: resolvedDropOff,
      pickupLocation: updatedPickupLocation,
      dropOffLocation: updatedDropOffLocation,
      destination: _swapLeadingGovernorate(
        destination,
        dropOffLocation?.governorate ?? dropOffGovernorate,
        dropOffName,
      ),
    );
  }

  static Map<String, dynamic>? _readCourierJson(Map<String, dynamic> json) {
    final candidates = [json['assignedCourier'], json['courier'], json['courierId']];

    for (final candidate in candidates) {
      if (candidate is Map<String, dynamic>) {
        return candidate;
      }
    }
    return null;
  }

  static Map<String, dynamic>? _readSellerJson(Map<String, dynamic> json) {
    final candidates = [
      json['seller'],
      json['sender'],
      json['sellerDetails'],
      json['senderDetails'],
      json['sellerId'],
      json['senderId'],
    ];

    for (final candidate in candidates) {
      if (candidate is Map<String, dynamic>) {
        return candidate;
      }
    }
    return null;
  }

  static String? _parseCourierId(Map<String, dynamic> json, CourierModel? assignedCourier) {
    final direct = _readString(json, const ['assignedCourierId', 'assigned_courier_id']);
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
      final label = _readString(statusDetails, const ['label', 'displayName', 'name']);
      if (label != null) {
        return label;
      }

      final key = _readString(statusDetails, const ['key', 'statusKey']);
      if (key != null) {
        return _formatStatusKey(key);
      }
    }

    final status = _readString(json, const ['status', 'statusKey', 'currentStatus']);
    if (status != null) {
      return _formatStatusKey(status);
    }

    return 'Unknown';
  }

  static String? _parseRecipientName(Map<String, dynamic> json) {
    final direct = _readString(json, const [
      'recipientName',
      'recipient_name',
      'receiverName',
      'receiver_name',
      'customerName',
      'customer_name',
    ]);
    if (direct != null && direct.isNotEmpty) {
      return direct;
    }

    for (final key in const [
      'recipientDetails',
      'recipient',
      'recipientId',
      'dropOffDetails',
      'dropoffDetails',
      'drop_off_details',
      'receiver',
      'receiverDetails',
      'customer',
      'customerDetails',
    ]) {
      final value = json[key];
      if (value is Map<String, dynamic>) {
        final name = _readPersonName(value);
        if (name != null && name.isNotEmpty) {
          return name;
        }
      }
    }

    return null;
  }

  static String? _parseDestination(Map<String, dynamic> json) {
    final direct = _readString(json, const ['destination', 'deliveryAddress', 'delivery_address', 'address']);
    if (direct != null) {
      return direct;
    }

    for (final key in const ['dropOffDetails', 'dropoffDetails', 'drop_off_details']) {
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

    for (final key in const ['pickUpDetails', 'pickupDetails', 'pick_up_details']) {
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

  static Map<String, dynamic>? _readDetailsMap(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final mapped = _asStringKeyMap(json[key]);
      if (mapped != null) {
        return mapped;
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

    final fromDetails = _readGovernorateValue(details, const ['governorate', 'governorateName']);
    if (fromDetails != null) {
      return fromDetails;
    }

    final location = _asStringKeyMap(details['location']);
    if (location == null) {
      return null;
    }
    return _readGovernorateValue(location, const ['governorate', 'governorateName']);
  }

  static String? _parseGovernorateId(Map<String, dynamic>? details) {
    if (details == null) {
      return null;
    }

    final fromDetails = _readGovernorateId(details);
    if (fromDetails != null) {
      return fromDetails;
    }

    final location = _asStringKeyMap(details['location']);
    if (location == null) {
      return null;
    }
    return _readGovernorateId(location);
  }

  static String? _parseRouteType(Map<String, dynamic> json) {
    final routeDetails = _asStringKeyMap(json['routeDetails']);
    if (routeDetails != null) {
      final type = _readString(routeDetails, const ['type', 'routeType']);
      if (type != null && type.trim().isNotEmpty) {
        return type.trim();
      }
    }
    return _readString(json, const ['routeType', 'route_type']);
  }

  static String? _parseCountry(Map<String, dynamic>? details) {
    if (details == null) {
      return null;
    }

    final location = details['location'];
    if (location is Map<String, dynamic>) {
      return _readString(location, const ['country', 'departureCountry', 'arrivalCountry']);
    }

    return _readString(details, const ['country', 'departureCountry', 'arrivalCountry']);
  }

  static ShipmentLocation? _parseLocation(dynamic details) {
    final detailsMap = _asStringKeyMap(details);
    if (detailsMap == null) {
      return null;
    }

    final location = _asStringKeyMap(detailsMap['location']);
    if (location != null) {
      return ShipmentLocation.fromJson(location);
    }

    final lat = _readDouble(detailsMap, const ['latitude', 'lat']);
    final lng = _readDouble(detailsMap, const ['longitude', 'lng', 'lon']);
    if (lat == null || lng == null) {
      return null;
    }

    return ShipmentLocation(
      latitude: lat,
      longitude: lng,
      address: _readString(detailsMap, const ['address']) ?? _formatLocationParts(detailsMap),
      governorate: _readGovernorateValue(detailsMap, const ['governorate', 'governorateName']),
      governorateId: _readGovernorateId(detailsMap),
    );
  }

  static String? _readLocationAddress(dynamic details) {
    if (details is! Map<String, dynamic>) {
      return null;
    }

    return _readString(details, const ['address']) ?? _formatLocationDestination(details);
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

  static List<StatusHistoryEntry> _parseTrackingStatusList(dynamic history, Map<String, dynamic> shipmentJson) {
    if (history is! List || history.isEmpty) {
      return const [];
    }

    final parsed = <StatusHistoryEntry>[];
    for (final item in history) {
      if (item is String && item.trim().isNotEmpty) {
        parsed.add(
          StatusHistoryEntry(
            status: item.trim(),
            timestamp: _readDateTime(shipmentJson, const ['updatedAt', 'createdAt']) ?? DateTime.now(),
          ),
        );
        continue;
      }
      if (item is Map) {
        parsed.add(StatusHistoryEntry.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return parsed;
  }

  static List<StatusHistoryEntry> _parseTrackingStatuses(Map<String, dynamic> json) {
    var richest = const <StatusHistoryEntry>[];
    for (final key in const [
      'trackingStatus',
      'trackingStatuses',
      'trackingHistory',
      'statusHistory',
      'status_history',
      'history',
      'timeline',
      'statusTimeline',
      'tracking_status',
    ]) {
      final parsed = _parseTrackingStatusList(json[key], json);
      if (parsed.length > richest.length) {
        richest = parsed;
      }
    }
    if (richest.isNotEmpty) {
      return richest;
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
        StatusHistoryEntry(status: status, timestamp: _readDateTime(json, const ['updatedAt', 'createdAt']) ?? DateTime.now()),
      ];
    }

    return const [];
  }
}

String? _parseShipmentRecipientPhone(Map<String, dynamic> json) {
  final direct = _readString(json, const [
    'recipientPhone',
    'recipient_phone',
    'phone',
    'recipientMobile',
    'recipient_mobile',
    'customerPhone',
    'customer_phone',
    'receiverPhone',
    'receiver_phone',
    'mobile',
  ]);
  if (direct != null && direct.isNotEmpty) {
    return direct;
  }

  for (final key in const [
    'recipientDetails',
    'recipient',
    'recipientId',
    'dropOffDetails',
    'dropoffDetails',
    'drop_off_details',
    'receiver',
    'receiverDetails',
    'customer',
    'customerDetails',
  ]) {
    final value = json[key];
    if (value is Map<String, dynamic>) {
      final phone = _readString(value, const [
        'phone',
        'phoneNumber',
        'phone_number',
        'mobile',
        'whatsapp',
        'recipientPhone',
        'recipient_phone',
        'financialPhone',
      ]);
      if (phone != null && phone.isNotEmpty) {
        return phone;
      }
    }
  }

  return null;
}

String? _parseSellerName(Map<String, dynamic> json, [SellerModel? seller]) {
  if (seller != null) {
    final fullName = seller.fullName;
    if (fullName.isNotEmpty && fullName != 'Unknown') {
      return fullName;
    }
    if (seller.businessName != null && seller.businessName!.trim().isNotEmpty) {
      return seller.businessName!.trim();
    }
  }

  final direct = _readString(json, const ['sellerName', 'seller_name', 'senderName', 'sender_name']);
  if (direct != null) {
    return direct;
  }

  for (final key in const ['sender', 'seller', 'senderDetails', 'sellerDetails', 'senderId']) {
    final value = json[key];
    if (value is Map<String, dynamic>) {
      final name = _readPersonName(value);
      if (name != null && name.isNotEmpty) {
        return name;
      }
      final businessName = _readString(value, const ['businessName', 'business_name']);
      if (businessName != null) {
        return businessName;
      }
    }
  }

  return null;
}

String? _parseSellerBusinessName(Map<String, dynamic> json, [SellerModel? seller]) {
  if (seller?.businessName != null && seller!.businessName!.trim().isNotEmpty) {
    return seller.businessName!.trim();
  }

  final direct = _readString(json, const ['sellerBusinessName', 'seller_business_name', 'businessName', 'business_name']);
  if (direct != null) {
    return direct;
  }

  for (final key in const ['sender', 'seller', 'senderDetails', 'sellerDetails']) {
    final value = json[key];
    if (value is Map<String, dynamic>) {
      final businessName = _readString(value, const ['businessName', 'business_name']);
      if (businessName != null) {
        return businessName;
      }
    }
  }

  return null;
}

String? _parseShipmentSellerPhone(Map<String, dynamic> json, [SellerModel? seller]) {
  if (seller?.phone != null && seller!.phone!.trim().isNotEmpty) {
    return seller.phone!.trim();
  }

  final direct = _readString(json, const ['sellerPhone', 'seller_phone', 'senderPhone', 'sender_phone']);
  if (direct != null) {
    return direct;
  }

  for (final key in const ['sender', 'seller', 'senderDetails', 'sellerDetails', 'senderId']) {
    final value = json[key];
    if (value is Map<String, dynamic>) {
      final phone = _readString(value, const [
        'phone',
        'phoneNumber',
        'phone_number',
        'mobile',
        'whatsapp',
        'financialPhone',
      ]);
      if (phone != null) {
        return phone;
      }
    }
  }

  return null;
}

String? _readPersonName(Map<String, dynamic> json) {
  final fullName = _readString(json, const [
    'name',
    'fullName',
    'displayName',
    'recipientName',
    'customerName',
    'receiverName',
  ]);
  if (fullName != null && fullName.isNotEmpty) {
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
    return _readString(value, const ['status', 'name', 'label', 'title', 'value']) ?? _readTrackingStatusValue(value['status']);
  }
  return value?.toString().trim().isNotEmpty == true ? value.toString().trim() : null;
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

Map<String, dynamic>? _asStringKeyMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return null;
}

String? _readGovernorateValue(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) {
      continue;
    }
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    if (value is num) {
      return value.toString();
    }
    final nested = _asStringKeyMap(value);
    if (nested == null) {
      continue;
    }
    for (final nestedKey in const ['name', 'label', 'title', 'governorate', 'governorateName']) {
      final nestedValue = nested[nestedKey];
      if (nestedValue is String && nestedValue.trim().isNotEmpty) {
        return nestedValue.trim();
      }
    }
  }
  return null;
}

String? _readGovernorateId(Map<String, dynamic> json) {
  final direct = _readIdString(json, const ['governorateId', 'governorate_id']);
  if (direct != null) {
    return direct;
  }

  final nested = _asStringKeyMap(json['governorate']);
  if (nested != null) {
    return _readIdString(nested, const ['_id', 'id', 'governorateId', 'governorate_id']);
  }

  final value = json['governorate'];
  if (value is String && _looksLikeGovernorateId(value)) {
    return value.trim();
  }
  if (value is num) {
    return value.toString();
  }
  return _deepFindGovernorateId(json, 3);
}

/// Last fallback: looks for any key that contains "governorate"
/// (for example `pickUpGovernorateId`) inside nested maps.
String? _deepFindGovernorateId(Map<String, dynamic> json, int depth) {
  for (final entry in json.entries) {
    final key = entry.key.toLowerCase();
    if (key.contains('hub')) {
      continue;
    }
    final value = entry.value;
    if (key.contains('governorate')) {
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is num) {
        return value.toString();
      }
      final nested = _asStringKeyMap(value);
      if (nested != null) {
        final id = _readIdString(nested, const ['_id', 'id', 'governorateId', 'governorate_id']);
        if (id != null) {
          return id;
        }
      }
    }
    if (depth > 0) {
      final nested = _asStringKeyMap(value);
      if (nested != null) {
        final found = _deepFindGovernorateId(nested, depth - 1);
        if (found != null) {
          return found;
        }
      }
    }
  }
  return null;
}

/// Looks at the top-level keys of the shipment for a governorate ID that
/// belongs to [side] ('pickup' or 'dropoff'), whatever the exact key spelling is.
String? _findRootGovernorateId(Map<String, dynamic> json, String side) {
  for (final entry in json.entries) {
    final key = entry.key.toLowerCase().replaceAll('_', '').replaceAll('-', '');
    if (!key.contains('governorate') || !key.contains(side)) {
      continue;
    }
    final value = entry.value;
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    if (value is num) {
      return value.toString();
    }
    final nested = _asStringKeyMap(value);
    if (nested != null) {
      final id = _readIdString(nested, const ['_id', 'id', 'governorateId', 'governorate_id']);
      if (id != null) {
        return id;
      }
    }
  }
  return null;
}

String? _readIdString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) {
      continue;
    }
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    if (value is num) {
      return value.toString();
    }
    final nested = _asStringKeyMap(value);
    if (nested != null) {
      final oid = nested[r'$oid'] ?? nested['oid'] ?? nested['_id'];
      if (oid is String && oid.trim().isNotEmpty) {
        return oid.trim();
      }
    }
  }
  return null;
}

bool _looksLikeGovernorateId(String value) {
  final trimmed = value.trim();
  if (trimmed.length == 24 && RegExp(r'^[a-fA-F0-9]+$').hasMatch(trimmed)) {
    return true;
  }
  return false;
}

/// Returns the governorate name for the first key found in [governoratesMap].
String? _findGovernorateName(Map<String, String> governoratesMap, List<String?> keys) {
  for (final key in keys) {
    final trimmed = key?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      continue;
    }
    final name = governoratesMap[trimmed];
    if (name != null) {
      return name;
    }
  }
  return null;
}

/// Address text is built as "governorate, district, street ...".
/// If the first part is the raw governorate value (an ID), swap it for [name].
String? _swapLeadingGovernorate(String? text, String? rawValue, String? name) {
  if (text == null || rawValue == null || name == null) {
    return text;
  }
  if (rawValue.isEmpty || rawValue == name) {
    return text;
  }
  if (text == rawValue) {
    return name;
  }
  if (text.startsWith('$rawValue, ')) {
    return '$name${text.substring(rawValue.length)}';
  }
  return text;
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
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
      continue;
    }
    if (value is num) {
      return value.toString();
    }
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
