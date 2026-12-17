// File: frontend/lib/widgets/error_banner.dart
import 'package:flutter/material.dart';

import 'package:khetconnect/l10n/l10n.dart';
import 'package:khetconnect/services/api_exception.dart';

/// Maps an [ApiException] to a localised, plain-language message.
String apiErrorMessage(AppLocalizations l, ApiException e) {
  switch (e.kind) {
    case ApiErrorKind.network:
      return l.errorNetwork;
    case ApiErrorKind.unauthorized:
      return l.errorSessionExpired;
    case ApiErrorKind.tooManyRequests:
      return l.errorTooMany;
    case ApiErrorKind.validation:
      return l.errorInvalidInput;
    case ApiErrorKind.server:
      return l.errorServer;
    case ApiErrorKind.badRequest:
    case ApiErrorKind.other:
      return l.errorGeneric;
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: scheme.onErrorContainer,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}