import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';
import '../../shared/states.dart';
import '../../shared/widgets.dart';
import '../certificates/certificates.dart';
import '../courses/course_repository.dart';
import 'content_blocks.dart';
import 'learning_models.dart';
import 'learning_repository.dart';
import 'quiz_screen.dart';

/// Modules and lessons of a course with my progress.
class OutlineScreen extends ConsumerWidget {
  const OutlineScreen(this.courseId, {super.key});
  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outline = ref.watch(outlineProvider(courseId));
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.course)),
      body: outline.when(
        loading: () => const SkeletonList(count: 4, height: 80),
        error: (e, _) => ErrorState(
          e,
          onRetry: () => ref.invalidate(outlineProvider(courseId)),
        ),
        data: (o) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            LinearProgressIndicator(value: o.fraction),
            const SizedBox(height: 6),
            Text('${o.done} of ${o.flat.length} lessons complete'),
            const SizedBox(height: 12),
            if (o.nextUnfinished case final next?)
              FilledButton(
                onPressed: () =>
                    context.push('/lesson/${next.id}?course=$courseId'),
                child: Text(
                  o.done == 0
                      ? context.l10n.startLearning
                      : context.l10n.continueLearning,
                ),
              ),
            const SizedBox(height: 12),
            for (final m in o.modules) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Text(
                  m.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final l in m.lessons)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    o.completed.contains(l.id)
                        ? Icons.check_circle
                        : l.isQuiz
                        ? Icons.quiz_outlined
                        : Icons.radio_button_unchecked,
                  ),
                  title: Text(l.title),
                  subtitle: Text(
                    [
                      l.typeLabelFor(context.l10n),
                      ?l.durationLabelFor(context.l10n),
                      if (o.completed.contains(l.id)) context.l10n.completed,
                    ].join(' · '),
                  ),
                  onTap: () => context.push('/lesson/${l.id}?course=$courseId'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen(this.lessonId, {super.key, this.courseId});
  final String lessonId;
  final String? courseId;
  @override
  ConsumerState<LessonScreen> createState() => _LessonState();
}

class _LessonState extends ConsumerState<LessonScreen> {
  bool _busy = false;
  SummaryResult? _requestedSummary;
  bool _summaryBusy = false;

  Future<void> _askSummary() async {
    setState(() => _summaryBusy = true);
    try {
      final r = await ref
          .read(learningRepositoryProvider)
          .requestSummary(widget.lessonId);
      if (mounted) setState(() => _requestedSummary = r);
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _summaryBusy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    // Fire and forget: progress tracking must never block reading.
    ref
        .read(learningRepositoryProvider)
        .start(widget.lessonId)
        .catchError((_) {});
  }

  Future<void> _complete(CourseOutline? o) async {
    final courseId = widget.courseId;
    if (courseId == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(learningRepositoryProvider)
          .complete(widget.lessonId, courseId);
      ref.invalidate(myEnrollmentsProvider);
      ref.invalidate(continueLearningProvider);
      ref.invalidate(outlineProvider(courseId));
      if (!mounted) return;
      final next = o?.neighbour(widget.lessonId, 1);
      if (next != null) {
        context.pushReplacement('/lesson/${next.id}?course=${widget.courseId}');
      } else {
        // The server issues the certificate when the course reaches 100%.
        ref.invalidate(certificatesProvider);
        final all = ref.read(outlineProvider(courseId)).value;
        if (all != null && all.nextUnfinished == null) {
          context.pushReplacement('/course/$courseId/complete');
        } else {
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = ref.watch(lessonProvider(widget.lessonId));
    final outline = widget.courseId == null
        ? null
        : ref.watch(outlineProvider(widget.courseId!)).value;
    final prev = outline?.neighbour(widget.lessonId, -1);
    final done = outline?.completed.contains(widget.lessonId) ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(lesson.value?.title ?? context.l10n.lesson)),
      body: lesson.when(
        loading: () => const SkeletonList(count: 4, height: 80),
        error: (e, _) => ErrorState(
          e,
          onRetry: () => ref.invalidate(lessonProvider(widget.lessonId)),
        ),
        data: (l) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (l.summary != null)
              _SummaryCard(l.summary!, draft: false)
            else if (_requestedSummary != null)
              _SummaryCard(
                _requestedSummary!.summary,
                draft: _requestedSummary!.isDraft,
              )
            else if (l.canRequestSummary)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _summaryBusy ? null : _askSummary,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(
                    _summaryBusy
                        ? context.l10n.writingSummary
                        : context.l10n.askForSummary,
                  ),
                ),
              ),
            for (final b in l.blocks)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: ContentBlockView(
                  b,
                  onOpenWeb: widget.courseId == null
                      ? null
                      : () => openExternal(
                          '${AppConfig.siteUrl}/courses/${widget.courseId}/lessons/${widget.lessonId}',
                        ),
                ),
              ),
            if (l.isQuiz && widget.courseId != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QuizScreen(
                      lessonId: l.id,
                      courseId: widget.courseId!,
                      onPassed: () => _complete(outline),
                    ),
                  ),
                ),
                child: Text(context.l10n.takeTheQuiz),
              ),
            ],
            const SizedBox(height: 24),
            if (widget.courseId == null)
              Text(context.l10n.openFromCourse)
            else
              Row(
                children: [
                  if (prev != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.pushReplacement(
                          '/lesson/${prev.id}?course=${widget.courseId}',
                        ),
                        child: Text(context.l10n.previous),
                      ),
                    ),
                  if (prev != null) const SizedBox(width: 12),
                  // A quiz lesson is completed by passing the quiz, not by a
                  // button that would let the learner skip it.
                  if (!(l.isQuiz && !done))
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _busy ? null : () => _complete(outline),
                        child: Text(
                          done
                              ? context.l10n.nextLessonButton
                              : context.l10n.markCompleteContinue,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(this.text, {required this.draft});
  final String text;
  final bool draft;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            draft ? context.l10n.aiSummaryDraft : context.l10n.summary,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          Text(text),
        ],
      ),
    ),
  );
}
