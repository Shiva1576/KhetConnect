// File: frontend/lib/providers/core_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:khetconnect/config/app_config.dart';
import 'package:khetconnect/services/api_client.dart';
import 'package:khetconnect/services/auth_service.dart';
import 'package:khetconnect/services/token_storage.dart';

import 'auth_provider.dart';

/// Overridden in main() with the real instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
      (ref) => throw UnimplementedError('Override in main()'),
);

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: AppConfig.baseUrl,
    onUnauthorized: () =>
        ref.read(authProvider.notifier).handleUnauthorized(),
  );
});

final authServiceProvider = Provider<AuthService>(
      (ref) => AuthService(ref.watch(apiClientProvider)),
);