// File: frontend/lib/screens/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/providers/auth_provider.dart';
import 'package:khetconnect/widgets/big_button.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Router moves on automatically once the auth state is known.
    Future.microtask(() => ref.read(authProvider.notifier).bootstrap());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final offline = ref.watch(authProvider).status == AuthStatus.offline;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.agriculture, size: 120, color: scheme.primary),
              const SizedBox(height: 24),
              Text(
                l.appName,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .displaySmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Text(
                l.tagline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 48),
              if (offline) ...[
                Icon(Icons.wifi_off, size: 48, color: scheme.error),
                const SizedBox(height: 12),
                Text(
                  l.errorNetwork,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 24),
                BigButton(
                  label: l.retry,
                  icon: Icons.refresh,
                  onPressed: () =>
                      ref.read(authProvider.notifier).bootstrap(),
                ),
              ] else
                const Center(child: CircularProgressIndicator(strokeWidth: 4)),
            ],
          ),
        ),
      ),
    );
  }
}