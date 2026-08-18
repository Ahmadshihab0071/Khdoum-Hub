import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/sign_in_response_model.dart';

class AuthService {
  AuthService(this._apiClient);

  final ApiClient _apiClient;

  Future<SignInResponseModel> signIn(String phone, String pin) async {
    final response = await _apiClient.post(
      '/hub-user/sign-in',
      body: {'phone': phone, 'pin': pin},
    );

    if (response is Map<String, dynamic>) {
      return SignInResponseModel.fromJson(response);
    }

    throw const ApiException('Invalid sign-in response');
  }
}
