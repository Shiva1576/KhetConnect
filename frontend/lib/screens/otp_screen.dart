// File: frontend/lib/screens/otp_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/providers/auth_provider.dart';
import 'package:khetconnect/providers/core_providers.dart';
import 'package:khetconnect/services/api_exception.dart';
import 'package:khetconnect/widgets/big_button.dart';
import 'package:khetconnect/widgets/error_banner.dart';
import 'package:khetconnect/widgets/step_scaffold.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone});

  /// E.164, e.g. +919876543210
  final String phone;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _resendCooldown = 30; // matches the backend cooldown

  final _controller = TextEditingController();
  Timer? _timer;
  int _secondsLeft = _resendCooldown;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendCooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
      }
      setState(() => _secondsLeft = _secondsLeft - 1);
    });
  }

  Future<void> _verify() async {
    if (_loading || _controller.text.length != 6) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // On success the router redirects away from this screen by itself.
      await ref
          .read(authProvider.notifier)
          .verifyOtp(widget.phone, _controller.text);
    } on ApiException catch (e) {
      if (!mounted) return;
      final l = context.l10n;
      setState(() {
        _error = switch (e.kind) {
          ApiErrorKind.badRequest => l.errorOtpInvalid,
          ApiErrorKind.tooManyRequests => l.errorOtpTooMany,
          _ => apiErrorMessage(l, e),
        };
        _controller.clear();
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).requestOtp(widget.phone);
      if (!mounted) return;
      _controller.clear();
      _startTimer();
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
    final canResend = _secondsLeft <= 0 && !_loading;

    return StepScaffold(
      icon: Icons.password,
      title: l.otpTitle,
      subtitle: l.codeSentTo(widget.phone),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_loading,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: 12,
            ),
            decoration: const InputDecoration(hintText: '······'),
            onChanged: (v) {
              setState(() => _error = null);
              if (v.length == 6) _verify(); // auto-submit
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            ErrorBanner(_error!),
          ],
          const SizedBox(height: 24),
          TextButton.icon(
            onPressed: canResend ? _resend : null,
            icon: const Icon(Icons.refresh),
            label: Text(
              _secondsLeft > 0 ? l.resendIn(_secondsLeft) : l.resendCode,
            ),
          ),
          TextButton.icon(
            onPressed: _loading ? null : () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.edit),
            label: Text(l.changeNumber),
          ),
        ],
      ),
      bottom: BigButton(
        label: l.verify,
        icon: Icons.check,
        loading: _loading,
        onPressed: _controller.text.length == 6 ? _verify : null,
      ),
    );
  }
}