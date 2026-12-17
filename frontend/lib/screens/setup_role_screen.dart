// File: frontend/lib/screens/setup_role_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/providers/profile_draft_provider.dart';
import 'package:khetconnect/widgets/big_button.dart';
import 'package:khetconnect/widgets/choice_card.dart';
import 'package:khetconnect/widgets/step_scaffold.dart';

/// Profile setup, step 3 of 4: role (farmer | provider | both).
class SetupRoleScreen extends ConsumerWidget {
  const SetupRoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final role = ref.watch(profileDraftProvider).role;
    final notifier = ref.read(profileDraftProvider.notifier);

    return StepScaffold(
      icon: Icons.agriculture,
      title: l.roleTitle,
      body: Column(
        children: [
          ChoiceCard(
            icon: Icons.search,
            label: l.roleFarmer,
            selected: role == 'farmer',
            onTap: () => notifier.setRole('farmer'),
          ),
          const SizedBox(height: 16),
          ChoiceCard(
            icon: Icons.handshake,
            label: l.roleProvider,
            selected: role == 'provider',
            onTap: () => notifier.setRole('provider'),
          ),
          const SizedBox(height: 16),
          ChoiceCard(
            icon: Icons.swap_horiz,
            label: l.roleBoth,
            selected: role == 'both',
            onTap: () => notifier.setRole('both'),
          ),
        ],
      ),
      bottom: BigButton(
        label: l.next,
        icon: Icons.arrow_forward,
        onPressed: () => context.push('/setup/place'),
      ),
    );
  }
}