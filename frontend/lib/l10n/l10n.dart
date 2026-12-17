// File: frontend/lib/l10n/l10n.dart
import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

/// Usage: `context.l10n.sendCode`
extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}