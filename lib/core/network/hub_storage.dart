import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/models/hub_access_model.dart';
import '../../features/auth/models/hub_user_model.dart';

class HubStorage {
  static const String _hubUserKey = 'hub_user';
  static const String _hubsKey = 'hub_access_list';
  static const String _selectedHubIdKey = 'selected_hub_id';

  Future<void> saveHubUser(HubUserModel hubUser) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_hubUserKey, jsonEncode(hubUser.toJson()));
  }

  Future<HubUserModel?> getHubUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_hubUserKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    return HubUserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveHubs(List<HubAccessModel> hubs) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(hubs.map((hub) => hub.toJson()).toList());
    await prefs.setString(_hubsKey, encoded);
  }

  Future<List<HubAccessModel>> getHubs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_hubsKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return [];
    }

    return decoded
        .map((hub) => HubAccessModel.fromJson(hub as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveSelectedHubId(String hubId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedHubIdKey, hubId);
  }

  Future<String?> getSelectedHubId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_selectedHubIdKey);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_hubUserKey);
    await prefs.remove(_hubsKey);
    await prefs.remove(_selectedHubIdKey);
  }
}
