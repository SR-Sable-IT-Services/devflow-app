import 'package:material_ui/material_ui.dart';

import 'gen/app_l10n.dart';

export 'gen/app_l10n.dart';

/// `context.l10n.signIn`. Falls back to English when the app has no
/// localisation delegate above it (plain widget tests), so a missing
/// delegate can never crash a screen.
extension L10nContext on BuildContext {
  AppL10n get l10n =>
      Localizations.of<AppL10n>(this, AppL10n) ??
      lookupAppL10n(const Locale('en'));
}

/// English strings for code that has no [BuildContext] (field validators
/// called from tests and helpers).
AppL10n get englishL10n => lookupAppL10n(const Locale('en'));
