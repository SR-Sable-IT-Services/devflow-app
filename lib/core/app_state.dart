import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main()` with the real instance (and in tests).
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(),
);

/// System / light / dark, remembered across launches.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const key = 'theme_mode';

  @override
  ThemeMode build() {
    final v = ref.read(sharedPrefsProvider).getString(key);
    return ThemeMode.values.firstWhere(
      (m) => m.name == v,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> set(ThemeMode m) async {
    state = m;
    await ref.read(sharedPrefsProvider).setString(key, m.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// The language the learner picked, or null to follow the phone's language.
/// Only languages the app has strings for are accepted.
class LocaleNotifier extends Notifier<Locale?> {
  static const key = 'locale';
  static const supported = [Locale('en'), Locale('hi')];

  @override
  Locale? build() {
    final v = ref.read(sharedPrefsProvider).getString(key);
    return supported.where((l) => l.languageCode == v).firstOrNull;
  }

  Future<void> set(Locale? l) async {
    state = l;
    final prefs = ref.read(sharedPrefsProvider);
    await (l == null
        ? prefs.remove(key)
        : prefs.setString(key, l.languageCode));
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(
  LocaleNotifier.new,
);

/// True after a refresh failed and the user was signed out. The shell shows a
/// one-time notice and resets it.
final sessionExpiredNoticeProvider = StateProvider<bool>((ref) => false);

@visibleForTesting
const themeModeKey = ThemeModeNotifier.key;
