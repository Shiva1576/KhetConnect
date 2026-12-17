// File: frontend/lib/widgets/language_options.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:khetconnect/providers/locale_provider.dart';

import 'choice_card.dart';

/// English / Hindi / Telugu cards. Tapping one switches the app language at once.
class LanguageOptions extends ConsumerWidget {
  const LanguageOptions({super.key});

  static const _options = [
    ('en', 'English'),
    ('hi', 'हिन्दी'),
    ('te', 'తెలుగు'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider).languageCode;
    return Column(
      children: [
        for (final (code, name) in _options) ...[
          ChoiceCard(
            icon: Icons.translate,
            label: name,
            selected: current == code,
            onTap: () => ref.read(localeProvider.notifier).setLanguage(code),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// Small globe button for AppBars; opens the language cards in a bottom sheet.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.language),
      tooltip: 'Language',
      onPressed: () {
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (_) => const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: LanguageOptions(),
          ),
        );
      },
    );
  }
}