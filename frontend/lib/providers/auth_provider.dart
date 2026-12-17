// File: frontend/lib/providers/auth_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:khetconnect/models/app_user.dart';
import 'package:khetconnect/services/api_exception.dart';

import 'core_providers.dart';
import 'locale_provider.dart';

enum AuthStatus {
  /// App just started, checking for a saved token.
  unknown,
  unauthenticated,
  authenticated,

  /// A token exists but the server could not be reached.
  offline,
}

class AuthState {
  const AuthState(this.status, [this.user]);
  final AuthStatus status;
  final AppUser? user;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState(AuthStatus.unknown);

  /// Called by the splash screen: restore the session from secure storage.
  Future<void> bootstrap() async {
    state = const AuthState(AuthStatus.unknown);
    final token = await ref.read(tokenStorageProvider).read();
    if (token == null) {
      state = const AuthState(AuthStatus.unauthenticated);
      return;
    }
    ref.read(apiClientProvider).authToken = token;
    try {
      final user = await ref.read(authServiceProvider).getMe();
      _applyServerLanguage(user);
      state = AuthState(AuthStatus.authenticated, user);
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized) {
        await handleUnauthorized();
      } else {
        state = const AuthState(AuthStatus.offline);
      }
    }
  }

  /// Throws [ApiException] on failure so the OTP screen can show a message.
  Future<void> verifyOtp(String phone, String otp) async {
    final session = await ref.read(authServiceProvider).verifyOtp(phone, otp);
    await ref.read(tokenStorageProvider).write(session.accessToken);
    ref.read(apiClientProvider).authToken = session.accessToken;
    _applyServerLanguage(session.user);
    // The router redirects automatically when this state changes.
    state = AuthState(AuthStatus.authenticated, session.user);
  }

  /// Sends the collected profile answers in one PATCH /users/me.
  Future<void> saveProfile({
    required String name,
    required String role,
    required String village,
    required String district,
  }) async {
    final user = await ref.read(authServiceProvider).updateMe({
      'name': name.trim(),
      'role': role,
      'village': village.trim(),
      'district': district.trim(),
      'language_pref': ref.read(localeProvider).languageCode,
    });
    state = AuthState(AuthStatus.authenticated, user);
  }

  /// Token rejected (expired / invalid): back to login. Safe to call twice.
  Future<void> handleUnauthorized() async {
    await ref.read(tokenStorageProvider).delete();
    ref.read(apiClientProvider).authToken = null;
    state = const AuthState(AuthStatus.unauthenticated);
  }

  Future<void> logout() => handleUnauthorized();

  /// For users who already finished setup, the saved server preference wins.
  /// For brand-new users the language they picked on this device wins.
  void _applyServerLanguage(AppUser user) {
    if (!user.needsProfileSetup &&
        LocaleNotifier.supported.contains(user.languagePref)) {
      ref.read(localeProvider.notifier).setLanguage(user.languagePref);
    }
  }
}

final authProvider =
NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);