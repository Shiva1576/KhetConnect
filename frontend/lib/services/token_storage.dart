// File: frontend/lib/services/token_storage.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the JWT in the Android Keystore-backed secure storage.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'access_token';
  final FlutterSecureStorage _storage;

  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      // Keystore data can become unreadable (e.g. after a device restore).
      // Treat as logged out.
      await delete();
      return null;
    }
  }

  Future<void> write(String token) => _storage.write(key: _key, value: token);

  Future<void> delete() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}