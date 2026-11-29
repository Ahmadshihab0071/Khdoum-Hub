/// Governorate from GET /api/governorates.
class GovernorateModel {
  final String id;
  final String name;
  final String? code;
  final String? country;

  const GovernorateModel({
    required this.id,
    required this.name,
    this.code,
    this.country,
  });

  factory GovernorateModel.fromJson(Map<String, dynamic> json) {
    // Shipments reference the governorate by `governorateId` (UUID),
    // not by the Mongo `_id`, so `governorateId` must be read first.
    final id = _readString(json, const [
      'governorateId',
      'governorate_id',
      'id',
      '_id',
    ]) ?? '';

    final name = _readString(json, const [
      'name',
      'governorateName',
      'governorate_name',
      'title',
      'label',
      'nameEn',
      'name_en',
    ]) ?? _readString(json, const ['nameAr', 'name_ar']) ?? '';

    final code = _readString(json, const ['code', 'governorateCode']);
    final country = _readString(json, const ['country', 'countryName']);

    return GovernorateModel(
      id: id,
      name: name,
      code: code,
      country: country,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (code != null) 'code': code,
    if (country != null) 'country': country,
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
