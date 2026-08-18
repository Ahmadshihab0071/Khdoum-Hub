class HubModel {
  const HubModel({
    required this.hubId,
    this.documentId,
    required this.name,
    required this.code,
    required this.contactPhone,
    required this.address,
    required this.isActive,
  });

  final String hubId;
  final String? documentId;
  final String name;
  final String code;
  final String contactPhone;
  final Map<String, dynamic> address;
  final bool isActive;

  /// ID for `/hub-user/hubs/:hubId/...` paths. Prefers Mongo `_id` when present.
  String get apiId {
    final documentId = this.documentId;
    if (documentId != null && documentId.isNotEmpty) {
      return documentId;
    }
    return hubId;
  }

  factory HubModel.fromJson(Map<String, dynamic> json) {
    final rawAddress = json['address'];
    final documentId = _readNonEmptyString(json, const ['_id', 'documentId']);
    final hubId = _readNonEmptyString(json, const ['hubId']) ?? documentId ?? '';
    return HubModel(
      hubId: hubId,
      documentId: documentId,
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      contactPhone: json['contactPhone']?.toString() ?? '',
      address: rawAddress is Map<String, dynamic>
          ? rawAddress
          : (rawAddress is Map ? Map<String, dynamic>.from(rawAddress) : {}),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hubId': hubId,
      if (documentId != null) '_id': documentId,
      'name': name,
      'code': code,
      'contactPhone': contactPhone,
      'address': address,
      'isActive': isActive,
    };
  }
}

String? _readNonEmptyString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) continue;
    final text = value.toString();
    if (text.isNotEmpty) {
      return text;
    }
  }
  return null;
}
