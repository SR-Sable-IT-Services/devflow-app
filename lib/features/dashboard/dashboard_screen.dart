import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../shared/nav.dart';
import '../../shared/states.dart';
import '../../shared/widgets.dart';
import '../auth/auth_controller.dart';
import '../certificates/certificates.dart';
import '../courses/course_models.dart';
import '../courses/course_repository.dart';
import '../learning/learning_repository.dart';

/// Numbers about the learner's own courses, worked out from the enrolment
/// list (the server has no statistics endpoint yet).
class LearningStats {
  const LearningStats(this.enrolled, this.completed, this.averageProgress);
  final int enrolled, completed;

  /// 0 to 100, across every enrolment.
  final double averageProgress;
  int get inProgress => enrolled - completed;

  factory LearningStats.of(List<Enrollment> all) {
    if (all.isEmpty) return const LearningStats(0, 0, 0);
    final done = all
        .where(
          (e) => e.progress >= 100 || e.status.toUpperCase() == 'COMPLETED',
        )
        .length;
    final avg =
        all.fold<double>(0, (a, e) => a + e.progress.clamp(0, 100)) /
        all.length;
    return LearningStats(all.length, done, avg);
  }
}

/// All of the learner's enrolments (pages are fetched until the last one;
/// capped so a runaway server cannot loop forever).
final allEnrollmentsProvider = FutureProvider<List<Enrollment>>((ref) async {
  final repo = ref.watch(courseRepositoryProvider);
  final out = <Enrollment>[];
  for (var page = 0; page < 25; page++) {
    final r = await repo.enrollmentsPage(page);
    out.addAll(r.items);
    if (r.last) break;
  }
  return out;
});

final learningStatsProvider = FutureProvider<LearningStats>(
  (ref) async =>
      LearningStats.of(await ref.watch(allEnrollmentsProvider.future)),
);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    if (ref.watch(authProvider).value == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.dashboard)),
        body: SignInPrompt(
          message: l.signInToSeeCourses,
          onSignIn: () => goToLogin(context),
        ),
      );
    }
    final stats = ref.watch(learningStatsProvider);
    final certs = ref.watch(certificatesProvider);
    final cont = ref.watch(continueLearningProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.dashboard)),
      body: stats.when(
        loading: () => const SkeletonList(count: 3, height: 90),
        error: (e, _) => ErrorState(
          e,
          onRetry: () => ref.invalidate(allEnrollmentsProvider),
        ),
        data: (s) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(allEnrollmentsProvider);
            ref.invalidate(certificatesProvider);
            ref.invalidate(continueLearningProvider);
            await ref.read(learningStatsProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (s.enrolled == 0)
                EmptyState(
                  icon: Icons.insights_outlined,
                  message: l.noActivityYet,
                  actionLabel: l.browseCourses,
                  onAction: () => context.go('/explore'),
                )
              else ...[
                Row(
                  children: [
                    _Stat(
                      l.statEnrolled,
                      '${s.enrolled}',
                      Icons.school_outlined,
                    ),
                    const SizedBox(width: 12),
                    _Stat(
                      l.tabInProgress,
                      '${s.inProgress}',
                      Icons.play_circle_outline,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _Stat(
                      l.tabCompleted,
                      '${s.completed}',
                      Icons.check_circle_outline,
                    ),
                    const SizedBox(width: 12),
                    _Stat(
                      l.statCertificates,
                      certs.value == null ? '–' : '${certs.value!.length}',
                      Icons.workspace_premium_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  l.overallProgress,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: (s.averageProgress / 100).clamp(0, 1),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('${s.averageProgress.round()}%'),
                  ],
                ),
                if (cont.value?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 24),
                  Text(
                    l.continueLearning,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final c in cont.value!.take(3))
                    Card(
                      child: ListTile(
                        title: Text(
                          c.courseTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: LinearProgressIndicator(
                            value: (c.progress / 100).clamp(0, 1),
                          ),
                        ),
                        trailing: Text('${c.progress.round()}%'),
                        onTap: () => c.nextLessonId != null
                            ? context.push(
                                '/lesson/${c.nextLessonId}?course=${c.courseId}',
                              )
                            : context.push('/course/${c.courseId}/learn'),
                      ),
                    ),
                ],
                if (certs.value?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.recentCertificates,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/certificates'),
                        child: Text(l.viewAll),
                      ),
                    ],
                  ),
                  for (final c in certs.value!.take(3))
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.workspace_premium_outlined),
                        title: Text(c.courseTitle),
                        subtitle: Text(c.number),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/certificate/${c.number}'),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon);
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(value, style: Theme.of(context).textTheme.headlineMedium),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    ),
  );
}
