import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/app_state.dart';
import '../../core/config.dart';
import '../../l10n/l10n.dart';
import '../learning/content_blocks.dart';

final _versionProvider = FutureProvider<String>((ref) async {
  try {
    final i = await PackageInfo.fromPlatform();
    return '${i.version} (${i.buildNumber})';
  } catch (_) {
    return '';
  }
});

String _languageName(AppL10n l, Locale? locale) =>
    switch (locale?.languageCode) {
      'en' => l.languageEnglish,
      'hi' => l.languageHindi,
      _ => l.languageSystem,
    };

Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final current = ref.read(localeProvider);
  final choice = await showDialog<Object?>(
    context: context,
    builder: (_) => SimpleDialog(
      title: Text(l.language),
      children: [
        for (final option in <Locale?>[null, ...LocaleNotifier.supported])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, option ?? 'system'),
            child: Row(
              children: [
                Expanded(child: Text(_languageName(l, option))),
                if (option == current) const Icon(Icons.check),
              ],
            ),
          ),
      ],
    ),
  );
  if (choice == null) return; // dismissed
  await ref.read(localeProvider.notifier).set(choice is Locale ? choice : null);
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final mode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final version = ref.watch(_versionProvider).value ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.appearance, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(l.themeSystem),
              ),
              ButtonSegment(value: ThemeMode.light, label: Text(l.themeLight)),
              ButtonSegment(value: ThemeMode.dark, label: Text(l.themeDark)),
            ],
            selected: {mode},
            onSelectionChanged: (s) =>
                ref.read(themeModeProvider.notifier).set(s.first),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.language),
            title: Text(l.language),
            subtitle: Text(_languageName(l, locale)),
            onTap: () => _pickLanguage(context, ref),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l.privacyPolicy),
            onTap: () => openExternal('${AppConfig.siteUrl}/privacy'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: Text(l.openSourceLicences),
            onTap: () => showLicensePage(
              context: context,
              applicationName: l.appName,
              applicationVersion: version,
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: Text(l.version),
            subtitle: Text(
              AppConfig.isProd ? version : '$version · ${AppConfig.env}',
            ),
          ),
        ],
      ),
    );
  }
}
