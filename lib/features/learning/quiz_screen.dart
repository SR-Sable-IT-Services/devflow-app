import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets.dart';
import 'learning_models.dart';
import 'learning_repository.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, required this.lessonId, this.onPassedOrDone});
  final String lessonId;

  /// Called when the learner finishes and chooses to continue.
  final VoidCallback? onPassedOrDone;

  @override
  ConsumerState<QuizScreen> createState() => _QuizState();
}

class _QuizState extends ConsumerState<QuizScreen> {
  QuizInfo? _quiz;
  String? _attemptId;
  List<QuizQuestion> _questions = const [];
  final Map<String, Set<String>> _answers = {};
  QuizResult? _result;
  Object? _error;
  bool _loading = true, _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _answers.clear();
    });
    try {
      final repo = ref.read(learningRepositoryProvider);
      final quizzes = await repo.quizzesForLesson(widget.lessonId);
      if (quizzes.isEmpty) throw StateError('no quiz');
      final quiz = quizzes.first;
      final attempt = await repo.startAttempt(quiz.id);
      final questions = await repo.questions(quiz.id);
      if (!mounted) return;
      setState(() {
        _quiz = quiz;
        _attemptId = attempt;
        _questions = questions;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e is StateError ? 'This lesson has no quiz yet.' : e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final r = await ref
          .read(learningRepositoryProvider)
          .submit(_attemptId!, _answers);
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_quiz?.title ?? 'Quiz')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? (_error is String
                  ? Center(child: Text(_error as String))
                  : ErrorView(_error!, onRetry: _load))
              : _result != null
                  ? _ResultView(
                      result: _result!,
                      onRetry: _load,
                      onContinue: () {
                        Navigator.of(context).pop();
                        widget.onPassedOrDone?.call();
                      })
                  : _questionsView(),
    );
  }

  Widget _questionsView() {
    final unanswered =
        _questions.where((q) => (_answers[q.id] ?? {}).isEmpty).length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      for (var i = 0; i < _questions.length; i++) ...[
        Text('${i + 1}. ${_questions[i].text}',
            style: Theme.of(context).textTheme.titleSmall),
        if (_questions[i].multi)
          const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text('Select all that apply')),
        for (final o in _questions[i].options) _option(_questions[i], o),
        const SizedBox(height: 16),
      ],
      FilledButton(
        onPressed: (_submitting || unanswered > 0) ? null : _submit,
        child: Text(_submitting
            ? 'Submitting…'
            : unanswered > 0
                ? '$unanswered unanswered'
                : 'Submit answers'),
      ),
    ]);
  }

  Widget _option(QuizQuestion q, QuizOption o) {
    final chosen = _answers[q.id]?.contains(o.id) ?? false;
    void toggle() => setState(() {
          final s = _answers.putIfAbsent(q.id, () => <String>{});
          if (q.multi) {
            chosen ? s.remove(o.id) : s.add(o.id);
          } else {
            s
              ..clear()
              ..add(o.id);
          }
        });
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(q.multi
          ? (chosen ? Icons.check_box : Icons.check_box_outline_blank)
          : (chosen ? Icons.radio_button_checked : Icons.radio_button_unchecked)),
      title: Text(o.text),
      onTap: toggle,
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView(
      {required this.result, required this.onRetry, required this.onContinue});
  final QuizResult result;
  final VoidCallback onRetry, onContinue;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(result.headline,
                style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 8),
            if (result.passed != null)
              Text(result.passed! ? 'Passed' : 'Not passed yet'),
            const SizedBox(height: 24),
            FilledButton(onPressed: onContinue, child: const Text('Continue')),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ]),
        ),
      );
}
