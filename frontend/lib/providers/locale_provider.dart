// File: frontend/lib/providers/locale_provider.dart
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core_providers.dart';

/// Current UI language. Saved on the device so it works before login.
class LocaleNotifier extends Notifier<Locale> {
  static const supported = ['en', 'hi', 'te'];
  static const _prefsKey = 'language_code';

  @override
  Locale build() {
    final saved = ref.read(sharedPreferencesProvider).getString(_prefsKey);
    if (saved != null && supported.contains(saved)) return Locale(saved);
    final device = PlatformDispatcher.instance.locale.languageCode;
    return Locale(supported.contains(device) ? device : 'en');
  }

  Future<void> setLanguage(String code) async {
    if (!supported.contains(code)) return;
    state = Locale(code);
    await ref.read(sharedPreferencesProvider).setString(_prefsKey, code);
  }
}

final localeProvider =
NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);