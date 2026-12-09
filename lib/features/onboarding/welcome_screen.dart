import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';

const onboardedKey = 'onboarded_v1';

/// Shown once, on first launch. Browsing never requires an account.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _go(WidgetRef ref, BuildContext context, String to) async {
    await ref.read(sharedPrefsProvider).setBool(onboardedKey, true);
    if (context.mounted) context.go(to);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    const points = [
      (
        Icons.play_circle_outline,
        'Learn by doing',
        'Short lessons, quizzes and projects.',
      ),
      (
        Icons.workspace_premium_outlined,
        'Earn certificates',
        'Finish a course and get a verifiable certificate.',
      ),
      (
        Icons.explore_outlined,
        'Browse freely',
        'Look around first; sign in only when you enrol.',
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 24),
                Semantics(
                  header: true,
                  child: Text(
                    'Welcome to Dev Flow Academy',
                    style: text.headlineMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Practical courses for working developers.',
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 28),
                for (final p in points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          p.$1,
                          size: 28,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.$2, style: text.titleMedium),
                              Text(p.$3, style: text.bodyMedium),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => _go(ref, context, '/explore'),
                  child: const Text('Browse courses'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => _go(ref, context, '/register'),
                  child: const Text('Create account'),
                ),
                TextButton(
                  onPressed: () => _go(ref, context, '/login'),
                  child: const Text('I already have an account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
