import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const DevFlowApp(),
    ),
  );
}

/// The SIL Open Font License requires the notice to ship with the app; show
/// it on the standard licences page.
void registerFontLicenses() {
  const fonts = {
    'Inter': 'assets/fonts/OFL-inter.txt',
    'Bricolage Grotesque': 'assets/fonts/OFL-bricolagegrotesque.txt',
    'JetBrains Mono': 'assets/fonts/OFL-jetbrainsmono.txt',
  };
  LicenseRegistry.addLicense(() async* {
    for (final e in fonts.entries) {
      yield LicenseEntryWithLineBreaks([
        e.key,
      ], await rootBundle.loadString(e.value));
    }
  });
}
