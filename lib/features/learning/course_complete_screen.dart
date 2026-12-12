import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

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
      appBar: AppBar(title: Text(context.l10n.courseComplete)),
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
                  context.l10n.youFinished,
                  style: text.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              if (cert != null)
                Text(
                  context.l10n.certReady(cert.courseTitle),
                  textAlign: TextAlign.center,
                )
              else if (certs.isLoading)
                Text(context.l10n.preparingCert, textAlign: TextAlign.center)
              else
                Text(
                  context.l10n.certStillPreparing,
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 24),
              if (cert != null) ...[
                FilledButton(
                  onPressed: () => context.push('/certificate/${cert.number}'),
                  child: Text(context.l10n.viewCertificate),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => ref.read(shareTextProvider)(
                    '${context.l10n.shareCompletion(cert.courseTitle)}\n'
                    '${cert.verifyUrl}',
                    subject: cert.courseTitle,
                  ),
                  icon: const Icon(Icons.share_outlined),
                  label: Text(context.l10n.share),
                ),
              ] else
                OutlinedButton(
                  onPressed: () => ref.invalidate(certificatesProvider),
                  child: Text(context.l10n.checkAgain),
                ),
              TextButton(
                onPressed: () => context.go('/learning'),
                child: Text(context.l10n.backToMyLearning),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
