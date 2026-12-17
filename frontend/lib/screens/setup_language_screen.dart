// File: frontend/lib/screens/setup_language_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/widgets/big_button.dart';
import 'package:khetconnect/widgets/language_options.dart';
import 'package:khetconnect/widgets/step_scaffold.dart';

/// Profile setup, step 1 of 4: language.
class SetupLanguageScreen extends StatelessWidget {
  const SetupLanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StepScaffold(
      icon: Icons.translate,
      title: l.languageTitle,
      body: const LanguageOptions(),
      bottom: BigButton(
        label: l.next,
        icon: Icons.arrow_forward,
        onPressed: () => context.push('/setup/name'),
      ),
    );
  }
}