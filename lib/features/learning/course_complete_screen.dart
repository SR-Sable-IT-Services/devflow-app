import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/sharing.dart';
import '../certificates/certificates.dart';

/// Shown after the last lesson is completed. The server issues the
/// certificate automatically at 100%, so it may take a moment to appear.
class CourseCompleteScreen extends ConsumerWidget {
  const CourseCompleteScreen(this.courseId, {super.key});
  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final certs = ref.watch(certificatesProvider);
    final cert = certs.value?.where((c) => c.courseId == courseId).firstOrNull;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Course complete')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.workspace_premium_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  'You finished the course!',
                  style: text.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              if (cert != null)
                Text(
                  'Your certificate for ${cert.courseTitle} is ready.',
                  textAlign: TextAlign.center,
                )
              else if (certs.isLoading)
                const Text(
                  'Preparing your certificate…',
                  textAlign: TextAlign.center,
                )
              else
                const Text(
                  'Your certificate is still being prepared.',
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 24),
              if (cert != null) ...[
                FilledButton(
                  onPressed: () => context.go('/certificates'),
                  child: const Text('View certificate'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => ref.read(shareTextProvider)(
                    'I completed ${cert.courseTitle} on Dev Flow Academy!\n'
                    '${cert.verifyUrl}',
                    subject: cert.courseTitle,
                  ),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                ),
              ] else
                OutlinedButton(
                  onPressed: () => ref.invalidate(certificatesProvider),
                  child: const Text('Check again'),
                ),
              TextButton(
                onPressed: () => context.go('/learning'),
                child: const Text('Back to my learning'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
