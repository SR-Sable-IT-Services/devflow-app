import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/providers.dart';
import '../learning/content_blocks.dart' show openExternal;

/// What `GET /app/config` says for this platform. Every field is optional:
/// the endpoint may not exist yet, and a missing value never blocks anyone.
class RemoteConfig {
  const RemoteConfig({
    this.minVersion,
    this.latestVersion,
    this.storeUrl,
    this.maintenance = false,
    this.maintenanceMessage,
    this.flags = const {},
  });

  static const none = RemoteConfig();

  final String? minVersion, latestVersion, storeUrl, maintenanceMessage;
  final bool maintenance;
  final Map<String, dynamic> flags;

  bool flag(String name, {bool orElse = true}) {
    final v = flags[name];
    return v is bool ? v : orElse;
  }

  factory RemoteConfig.fromJson(Object? json, {required bool ios}) {
    if (json is! Map) return none;
    String? str(Object? v) => v is String && v.isNotEmpty ? v : null;
    final p = json[ios ? 'ios' : 'android'];
    final m = json['maintenance'];
    final f = json['flags'];
    return RemoteConfig(
      minVersion: p is Map ? str(p['minVersion']) : null,
      latestVersion: p is Map ? str(p['latestVersion']) : null,
      storeUrl: p is Map ? str(p['storeUrl']) : null,
      maintenance: m is Map && m['enabled'] == true,
      maintenanceMessage: m is Map ? str(m['message']) : null,
      // Top-level flags apply to both platforms; a platform's own `flags`
      // override them.
      flags: {
        if (f is Map) ...Map<String, dynamic>.from(f),
        if (p is Map && p['flags'] is Map)
          ...Map<String, dynamic>.from(p['flags'] as Map),
      },
    );
  }

  /// True when [current] is older than [minVersion].
  bool requiresUpdate(String current) =>
      minVersion != null && compareVersions(current, minVersion!) < 0;
}

/// Compares `major.minor.patch` (extra parts or a `+build` suffix are
/// ignored; non-numeric parts count as 0). Negative when [a] < [b].
int compareVersions(String a, String b) {
  List<int> parts(String v) => [
    for (final s in v.split('+').first.split('.')) int.tryParse(s) ?? 0,
  ];
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d.sign;
  }
  return 0;
}

final appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

final remoteConfigProvider = FutureProvider<RemoteConfig>((ref) async {
  try {
    final data = await ref.watch(apiClientProvider).get('/app/config');
    return RemoteConfig.fromJson(
      data,
      ios: defaultTargetPlatform == TargetPlatform.iOS,
    );
  } catch (_) {
    return RemoteConfig.none; // not deployed yet, offline, bad JSON: no gate
  }
});

/// Blocks the app only for maintenance or a forced update. While loading or
/// on any failure the app is shown normally.
class AppGate extends ConsumerWidget {
  const AppGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cfg = ref.watch(remoteConfigProvider).value ?? RemoteConfig.none;
    if (cfg.maintenance) {
      return _Blocked(
        icon: Icons.build_outlined,
        title: 'We will be right back',
        message:
            cfg.maintenanceMessage ??
            'Dev Flow Academy is down for maintenance. Please try again soon.',
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(remoteConfigProvider),
      );
    }
    final version = ref.watch(appVersionProvider).value;
    if (version != null && cfg.requiresUpdate(version)) {
      return _Blocked(
        icon: Icons.system_update_outlined,
        title: 'Update required',
        message: 'Please update Dev Flow Academy to keep learning.',
        actionLabel: cfg.storeUrl == null ? null : 'Update',
        onAction: () => openExternal(cfg.storeUrl),
      );
    }
    return child;
  }
}

class _Blocked extends StatelessWidget {
  const _Blocked({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 56,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (actionLabel != null) ...[
                const SizedBox(height: 24),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
