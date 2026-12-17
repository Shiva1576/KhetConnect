// File: frontend/lib/services/auth_service.dart
import 'package:khetconnect/models/app_user.dart';
import 'package:khetconnect/models/auth_session.dart';

import 'api_client.dart';

/// Auth + own-profile endpoints (API_CONTRACT.md: Auth, Users).
class AuthService {
  AuthService(this._api);
  final ApiClient _api;

  Future<void> requestOtp(String phoneE164) async {
    await _api.post('/auth/request-otp', body: {'phone_number': phoneE164});
  }

  Future<AuthSession> verifyOtp(String phoneE164, String otp) async {
    final data = await _api.post(
      '/auth/verify-otp',
      body: {'phone_number': phoneE164, 'otp': otp},
    );
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  Future<AppUser> getMe() async {
    final data = await _api.get('/users/me');
    return AppUser.fromJson(data as Map<String, dynamic>);
  }

  Future<AppUser> updateMe(Map<String, dynamic> fields) async {
    final data = await _api.patch('/users/me', body: fields);
    return AppUser.fromJson(data as Map<String, dynamic>);
  }
}