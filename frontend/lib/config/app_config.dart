// File: frontend/lib/config/app_config.dart
// ============================================================================
//  >>> THE FILE YOU WILL EDIT MOST OFTEN <<<
//  Change `environment` below to point the app at a different backend.
//  Or override without editing:
//    flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8001/api/v1
// ============================================================================

enum AppEnvironment { emulator, phoneOnLan, production }

class AppConfig {
  AppConfig._();

  /// <<< SWITCH HERE >>>
  static const AppEnvironment environment = AppEnvironment.emulator;

  /// Android emulator -> your PC's localhost. Dev server runs on port 8001.
  static const String _emulatorUrl = 'http://10.0.2.2:8001/api/v1';

  /// Physical phone on the same Wi-Fi: put your PC's LAN IP here (ipconfig).
  /// The backend must then be started with --host 0.0.0.0 (not 127.0.0.1)
  /// and Windows Firewall must allow the port.
  static const String _phoneOnLanUrl = 'http://192.168.1.100:8001/api/v1';

  /// Deployed backend (must be https).
  static const String _productionUrl = 'https://api.khetconnect.example/api/v1';

  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    switch (environment) {
      case AppEnvironment.emulator:
        return _emulatorUrl;
      case AppEnvironment.phoneOnLan:
        return _phoneOnLanUrl;
      case AppEnvironment.production:
        return _productionUrl;
    }
  }
}