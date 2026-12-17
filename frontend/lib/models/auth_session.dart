// File: frontend/lib/models/auth_session.dart
import 'app_user.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.isNewUser,
    required this.user,
  });

  final String accessToken;
  final bool isNewUser;
  final AppUser user;

  factory AuthSession.fromJson(Map<String, dynamic> j) {
    return AuthSession(
      accessToken: j['access_token'] as String,
      isNewUser: (j['is_new_user'] as bool?) ?? false,
      user: AppUser.fromJson(j['user'] as Map<String, dynamic>),
    );
  }
}