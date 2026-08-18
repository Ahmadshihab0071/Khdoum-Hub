import 'hub_model.dart';

class HubAccessModel {
  const HubAccessModel({
    required this.hubId,
    required this.role,
    required this.accessIsActive,
    required this.hub,
  });

  final String hubId;
  final String role;
  final bool accessIsActive;
  final HubModel hub;

  factory HubAccessModel.fromJson(Map<String, dynamic> json) {
    final rawHub = json['hub'];
    final rawHubId = json['hubId'];
    final hubJson = rawHub is Map<String, dynamic>
        ? rawHub
        : (rawHubId is Map<String, dynamic> ? rawHubId : null);
    final hub = hubJson != null ? HubModel.fromJson(hubJson) : null;

    String? hubId;
    if (rawHubId is String && rawHubId.isNotEmpty) {
      hubId = rawHubId;
    } else if (rawHubId is Map<String, dynamic>) {
      hubId = rawHubId['hubId']?.toString() ?? rawHubId['_id']?.toString();
    }
    hubId ??= hub?.apiId;

    if (hubId == null || hubId.isEmpty) {
      throw FormatException('Hub access is missing hubId: $json');
    }

    return HubAccessModel(
      hubId: hubId,
      role: json['role']?.toString() ?? '',
      accessIsActive: json['accessIsActive'] as bool? ??
          json['isActive'] as bool? ??
          json['active'] as bool? ??
          true,
      hub: hub ??
          HubModel(
            hubId: hubId,
            name: '',
            code: '',
            contactPhone: '',
            address: const {},
            isActive: true,
          ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hubId': hubId,
      'role': role,
      'accessIsActive': accessIsActive,
      'hub': hub.toJson(),
    };
  }
}
