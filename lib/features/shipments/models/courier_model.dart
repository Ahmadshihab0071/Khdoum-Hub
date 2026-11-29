/// Courier from GET /api/hub-user/couriers (and shipment-embedded courier objects).
///
/// Assign-courier uses [userId] (UUID). Do not use Mongo `_id` — it is not the
/// assignable courier identifier.
class CourierModel {
  /// Hub-user UUID sent as `courierId` when assigning a shipment.
  final String userId;
  final String name;
  final String? phone;

  final String? firstName;
  final String? lastName;

  /// Present on some shipment-embedded courier payloads; not expected from the
  /// couriers list API. Kept so existing shipment UI keeps compiling.
  final String vehicleType;

  const CourierModel({
    required this.userId,
    required this.name,
    this.phone,
    this.firstName,
    this.lastName,
    this.vehicleType = '',
  });

  /// Alias for existing shipment/detail UI (`courier.id`).
  String get id => userId;

  factory CourierModel.fromJson(Map<String, dynamic> json) {
    // Prefer userId only — never treat `_id` as the assignable id.
    final userId =
        _readString(json, const ['userId', 'courierId']) ?? '';

    final firstName = _readString(json, const ['firstName', 'first_name']);
    final lastName = _readString(json, const ['lastName', 'last_name']);

    final name =
        _readString(json, const [
          'name',
          'fullName',
          'courierName',
          'displayName',
        ]) ??
        _readCombinedName(json) ??
        'Unknown';

    final phone = _readString(json, const [
      'phone',
      'phoneNumber',
      'phone_number',
      'mobile',
      'mobileNumber',
    ]);

    final vehicleType =
        _readString(json, const ['vehicleType', 'vehicle', 'vehicle_type']) ??
        '';

    return CourierModel(
      userId: userId,
      name: name,
      phone: phone,
      firstName: firstName,
      lastName: lastName,
      vehicleType: vehicleType,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'name': name,
    if (firstName != null) 'firstName': firstName,
    if (lastName != null) 'lastName': lastName,
    if (phone != null) 'phone': phone,
    if (vehicleType.isNotEmpty) 'vehicleType': vehicleType,
  };

  static String? _readCombinedName(Map<String, dynamic> json) {
    final first = _readString(json, const ['firstName', 'first_name']) ?? '';
    final last = _readString(json, const ['lastName', 'last_name']) ?? '';
    final combined = '$first $last'.trim();
    return combined.isEmpty ? null : combined;
  }
}

String? _readString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) continue;
    if (value is String && value.isNotEmpty) {
      return value;
    }
    final text = value.toString();
    if (text.isNotEmpty) {
      return text;
    }
  }
  return null;
}
