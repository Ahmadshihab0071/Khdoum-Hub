import 'hub_access_model.dart';
import 'hub_user_model.dart';

class SignInResponseModel {
  const SignInResponseModel({
    required this.message,
    required this.token,
    required this.hubUser,
    required this.hubs,
  });

  final String message;
  final String token;
  final HubUserModel hubUser;
  final List<HubAccessModel> hubs;

  factory SignInResponseModel.fromJson(Map<String, dynamic> json) {
    final hubsJson = json['hubs'];
    return SignInResponseModel(
      message: json['message'] as String? ?? '',
      token: json['token'] as String,
      hubUser: HubUserModel.fromJson(json['hubUser'] as Map<String, dynamic>),
      hubs: hubsJson is List
          ? hubsJson
              .map((hub) => HubAccessModel.fromJson(hub as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}
