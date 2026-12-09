import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets.dart';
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
      appBar: AppBar(title: const Text('Course')),
      body: outline.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(e,
            onRetry: () => ref.invalidate(outlineProvider(courseId))),
        data: (o) => ListView(padding: const EdgeInsets.all(16), children: [
          LinearProgressIndicator(value: o.fraction),
          const SizedBox(height: 6),
          Text('${o.done} of ${o.flat.length} lessons complete'),
          const SizedBox(height: 12),
          if (o.nextUnfinished case final next?)
            FilledButton(
              onPressed: () => context.push('/lesson/${next.id}?course=$courseId'),
              child: Text(o.done == 0 ? 'Start learning' : 'Continue learning'),
            ),
          const SizedBox(height: 12),
          for (final m in o.modules) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child:
                  Text(m.title, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final l in m.lessons)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(o.completed.contains(l.id)
                    ? Icons.check_circle
                    : l.isQuiz
                        ? Icons.quiz_outlined
                        : Icons.radio_button_unchecked),
                title: Text(l.title),
                onTap: () =>
                    context.push('/lesson/${l.id}?course=$courseId'),
              ),
          ],
        ]),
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
  bool _summaryAsked = false, _summaryBusy = false;

  Future<void> _askSummary() async {
    setState(() => _summaryBusy = true);
    try {
      await ref.read(learningRepositoryProvider).requestSummary(widget.lessonId);
      if (!mounted) return;
      setState(() => _summaryAsked = true);
      showMessage(context, 'Summary requested. It will appear here once it is ready.');
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _summaryBusy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    // Fire and forget: progress tracking must never block reading.
    ref.read(learningRepositoryProvider).start(widget.lessonId).catchError((_) {});
  }

  Future<void> _complete(CourseOutline? o) async {
    setState(() => _busy = true);
    try {
      await ref.read(learningRepositoryProvider).complete(widget.lessonId);
      ref.invalidate(myEnrollmentsProvider);
      if (widget.courseId != null) ref.invalidate(outlineProvider(widget.courseId!));
      if (!mounted) return;
      final next = o?.neighbour(widget.lessonId, 1);
      if (next != null) {
        context.pushReplacement('/lesson/${next.id}?course=${widget.courseId}');
      } else {
        showMessage(context, 'Course content complete. Nice work!');
        context.pop();
      }
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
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
      appBar: AppBar(title: Text(lesson.value?.title ?? 'Lesson')),
      body: lesson.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(e,
            onRetry: () => ref.invalidate(lessonProvider(widget.lessonId))),
        data: (l) => ListView(padding: const EdgeInsets.all(16), children: [
          if (l.summary != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Summary',
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 6),
                      Text(l.summary!),
                    ]),
              ),
            ),
          if (l.canRequestSummary)
            Align(
              alignment: Alignment.centerLeft,
              child: _summaryAsked
                  ? const Chip(
                      avatar: Icon(Icons.check, size: 18),
                      label: Text('Summary requested'))
                  : OutlinedButton.icon(
                      onPressed: _summaryBusy ? null : _askSummary,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: Text(_summaryBusy
                          ? 'Requesting…'
                          : 'Ask for a summary'),
                    ),
            ),
          for (final b in l.blocks)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ContentBlockView(b),
            ),
          if (l.isQuiz) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => QuizScreen(
                      lessonId: l.id, onPassedOrDone: () => _complete(outline)))),
              child: const Text('Take the quiz'),
            ),
          ],
          const SizedBox(height: 24),
          Row(children: [
            if (prev != null)
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.pushReplacement(
                      '/lesson/${prev.id}?course=${widget.courseId}'),
                  child: const Text('Previous'),
                ),
              ),
            if (prev != null) const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _busy ? null : () => _complete(outline),
                child: Text(done ? 'Next lesson' : 'Mark complete & continue'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
