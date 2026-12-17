// File: frontend/lib/screens/setup_name_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/providers/profile_draft_provider.dart';
import 'package:khetconnect/widgets/big_button.dart';
import 'package:khetconnect/widgets/step_scaffold.dart';

/// Profile setup, step 2 of 4: name.
class SetupNameScreen extends ConsumerStatefulWidget {
  const SetupNameScreen({super.key});

  @override
  ConsumerState<SetupNameScreen> createState() => _SetupNameScreenState();
}

class _SetupNameScreenState extends ConsumerState<SetupNameScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: ref.read(profileDraftProvider).name);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _valid {
    final t = _controller.text.trim();
    return t.isNotEmpty && t.length <= 100;
  }

  void _next() {
    if (!_valid) return;
    ref.read(profileDraftProvider.notifier).setName(_controller.text.trim());
    context.push('/setup/role');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StepScaffold(
      icon: Icons.person,
      title: l.nameTitle,
      body: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 100,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        decoration: InputDecoration(hintText: l.nameHint, counterText: ''),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _next(),
      ),
      bottom: BigButton(
        label: l.next,
        icon: Icons.arrow_forward,
        onPressed: _valid ? _next : null,
      ),
    );
  }
}