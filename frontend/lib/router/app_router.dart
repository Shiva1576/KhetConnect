// File: frontend/lib/router/app_router.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:khetconnect/providers/auth_provider.dart';
import 'package:khetconnect/screens/home_screen.dart';
import 'package:khetconnect/screens/otp_screen.dart';
import 'package:khetconnect/screens/phone_screen.dart';
import 'package:khetconnect/screens/setup_language_screen.dart';
import 'package:khetconnect/screens/setup_name_screen.dart';
import 'package:khetconnect/screens/setup_place_screen.dart';
import 'package:khetconnect/screens/setup_role_screen.dart';
import 'package:khetconnect/screens/splash_screen.dart';

/// Screens that only make sense while logged out / starting up.
const _preLoginRoutes = ['/splash', '/phone', '/otp'];

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run `redirect` whenever the auth state changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider, (prev, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;

      switch (auth.status) {
        case AuthStatus.unknown:
        case AuthStatus.offline:
          return loc == '/splash' ? null : '/splash';

        case AuthStatus.unauthenticated:
          return (loc == '/phone' || loc == '/otp') ? null : '/phone';

        case AuthStatus.authenticated:
          final inSetup = loc.startsWith('/setup');
          if (auth.user!.needsProfileSetup) {
            return inSetup ? null : '/setup/language';
          }
          // Profile done: keep users out of login/setup screens.
          // Later stages add their own routes; they pass through (null).
          if (inSetup || _preLoginRoutes.contains(loc)) return '/home';
          return null;
      }
    },
    routes: [
      GoRoute(path: '/splash', builder: (c, s) => const SplashScreen()),
      GoRoute(path: '/phone', builder: (c, s) => const PhoneScreen()),
      GoRoute(
        path: '/otp',
        redirect: (c, s) => s.extra is String ? null : '/phone',
        builder: (c, s) => OtpScreen(phone: s.extra! as String),
      ),
      GoRoute(
        path: '/setup/language',
        builder: (c, s) => const SetupLanguageScreen(),
      ),
      GoRoute(path: '/setup/name', builder: (c, s) => const SetupNameScreen()),
      GoRoute(path: '/setup/role', builder: (c, s) => const SetupRoleScreen()),
      GoRoute(
        path: '/setup/place',
        builder: (c, s) => const SetupPlaceScreen(),
      ),
      GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
    ],
  );
});