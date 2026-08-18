class ShelfModel {
  const ShelfModel({
    required this.shelfId,
    required this.name,
    required this.rackNumber,
    required this.rowNumber,
    this.levelNumber,
    this.description,
    required this.isActive,
  });

  final String shelfId;
  final String name;
  final String rackNumber;
  final String rowNumber;
  final String? levelNumber;
  final String? description;
  final bool isActive;

  factory ShelfModel.fromJson(Map<String, dynamic> json) {
    return ShelfModel(
      shelfId: _readString(json, const ['shelfId', 'id', '_id']) ?? '',
      name: _readString(json, const ['name']) ?? '',
      rackNumber: _readString(json, const ['rackNumber', 'rack_number']) ?? '',
      rowNumber: _readString(json, const ['rowNumber', 'row_number']) ?? '',
      levelNumber: _readString(json, const ['levelNumber', 'level_number']),
      description: _readString(json, const ['description']),
      isActive: _readBool(json, const ['isActive', 'is_active', 'active']),
    );
  }

  /// Payload for create/update. Excludes backend-generated [shelfId].
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'rackNumber': rackNumber,
      'rowNumber': rowNumber,
      if (levelNumber != null) 'levelNumber': levelNumber,
      if (description != null) 'description': description,
      'isActive': isActive,
    };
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

bool _readBool(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value == null) continue;
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final normalized = value.toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
  }
  return true;
}
