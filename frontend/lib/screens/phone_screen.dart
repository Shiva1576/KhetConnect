// File: frontend/lib/screens/phone_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/providers/core_providers.dart';
import 'package:khetconnect/services/api_exception.dart';
import 'package:khetconnect/widgets/big_button.dart';
import 'package:khetconnect/widgets/error_banner.dart';
import 'package:khetconnect/widgets/language_options.dart';
import 'package:khetconnect/widgets/step_scaffold.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  // India mobile numbers: 10 digits starting with 6-9 (matches the backend rule).
  bool get _valid => RegExp(r'^[6-9]\d{9}$').hasMatch(_controller.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_valid || _loading) return;
    final phone = '+91${_controller.text}';
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).requestOtp(phone);
      if (!mounted) return;
      context.push('/otp', extra: phone);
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
      icon: Icons.phone_android,
      title: l.phoneTitle,
      subtitle: l.phoneSubtitle,
      actions: const [LanguageButton()],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
            decoration: InputDecoration(
              prefixText: '+91  ',
              prefixStyle: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
              ),
              hintText: l.phoneHint,
              errorText: (_controller.text.length == 10 && !_valid)
                  ? l.errorPhoneInvalid
                  : null,
            ),
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _send(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            ErrorBanner(_error!),
          ],
        ],
      ),
      bottom: BigButton(
        label: l.sendCode,
        icon: Icons.sms,
        loading: _loading,
        onPressed: _valid ? _send : null,
      ),
    );
  }
}