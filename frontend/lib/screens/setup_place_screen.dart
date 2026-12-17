// File: frontend/lib/screens/setup_place_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/providers/auth_provider.dart';
import 'package:khetconnect/providers/profile_draft_provider.dart';
import 'package:khetconnect/services/api_exception.dart';
import 'package:khetconnect/widgets/big_button.dart';
import 'package:khetconnect/widgets/error_banner.dart';
import 'package:khetconnect/widgets/step_scaffold.dart';

/// Profile setup, step 4 of 4: village + district, then save everything.
class SetupPlaceScreen extends ConsumerStatefulWidget {
  const SetupPlaceScreen({super.key});

  @override
  ConsumerState<SetupPlaceScreen> createState() => _SetupPlaceScreenState();
}

class _SetupPlaceScreenState extends ConsumerState<SetupPlaceScreen> {
  late final TextEditingController _village;
  late final TextEditingController _district;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final d = ref.read(profileDraftProvider);
    _village = TextEditingController(text: d.village);
    _district = TextEditingController(text: d.district);
  }

  @override
  void dispose() {
    _village.dispose();
    _district.dispose();
    super.dispose();
  }

  bool _ok(String s) => s.trim().isNotEmpty && s.trim().length <= 100;
  bool get _valid => _ok(_village.text) && _ok(_district.text);

  Future<void> _finish() async {
    if (!_valid || _loading) return;
    final notifier = ref.read(profileDraftProvider.notifier);
    notifier.setVillage(_village.text.trim());
    notifier.setDistrict(_district.text.trim());
    final draft = ref.read(profileDraftProvider);

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // On success the router redirects to /home by itself.
      await ref.read(authProvider.notifier).saveProfile(
        name: draft.name,
        role: draft.role,
        village: draft.village,
        district: draft.district,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(context.l10n, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StepScaffold(
      icon: Icons.location_on,
      title: l.placeTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _village,
            autofocus: true,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.home_work),
              hintText: l.villageHint,
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _district,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.map),
              hintText: l.districtHint,
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _finish(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            ErrorBanner(_error!),
          ],
        ],
      ),
      bottom: BigButton(
        label: l.finish,
        icon: Icons.check,
        loading: _loading,
        onPressed: _valid ? _finish : null,
      ),
    );
  }
}