/// Seller from shipment-embedded seller objects.
class SellerModel {
  final String userId;
  final String firstName;
  final String lastName;
  final String? businessName;
  final String? phone;

  const SellerModel({
    required this.userId,
    this.firstName = '',
    this.lastName = '',
    this.businessName,
    this.phone,
  });

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    if (combined.isNotEmpty) return combined;
    if (businessName != null && businessName!.trim().isNotEmpty) return businessName!.trim();
    return 'Unknown';
  }

  factory SellerModel.fromJson(Map<String, dynamic> json) {
    final userId =
        _readString(json, const ['userId', 'sellerId', 'senderId', '_id']) ?? '';

    final firstName =
        _readString(json, const ['firstName', 'first_name']) ?? '';

    final lastName =
        _readString(json, const ['lastName', 'last_name']) ?? '';

    final businessName = _readString(json, const [
      'businessName',
      'business_name',
    ]);

    final phone = _readString(json, const [
      'phone',
      'phoneNumber',
      'phone_number',
      'mobile',
      'mobileNumber',
      'whatsapp',
    ]);

    return SellerModel(
      userId: userId,
      firstName: firstName,
      lastName: lastName,
      businessName: businessName,
      phone: phone,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'firstName': firstName,
    'lastName': lastName,
    if (businessName != null) 'businessName': businessName,
    if (phone != null) 'phone': phone,
  };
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
