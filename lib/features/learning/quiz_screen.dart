import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../shared/states.dart';
import '../../shared/widgets.dart';
import '../courses/course_repository.dart';
import 'learning_models.dart';
import 'learning_repository.dart';

enum _Stage { intro, answering, result }

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({
    super.key,
    required this.lessonId,
    required this.courseId,
    this.onPassed,
  });
  final String lessonId, courseId;

  /// Called after a passing attempt when the learner taps Continue.
  final VoidCallback? onPassed;

  @override
  ConsumerState<QuizScreen> createState() => _QuizState();
}

class _QuizState extends ConsumerState<QuizScreen> {
  _Stage _stage = _Stage.intro;
  QuizInfo? _quiz;
  List<QuizQuestion> _questions = const [];
  String? _attemptId;
  final Map<String, Set<int>> _choices = {};
  final Map<String, String> _text = {};
  QuizResult? _result;
  Object? _error;
  bool _loading = true, _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Loads the quiz and its questions only. No attempt is created yet, so
  /// just opening the screen never uses up one of the quiz's attempts.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(learningRepositoryProvider);
      final quizzes = await repo.quizzesForLesson(widget.lessonId);
      if (quizzes.isEmpty) {
        throw ApiException(
          'This lesson has no quiz yet.',
          kind: ApiErrorKind.noQuiz,
        );
      }
      final qs = await repo.questions(quizzes.first.id);
      if (!mounted) return;
      setState(() {
        _quiz = quizzes.first;
        _questions = qs;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => (_error = e, _loading = false));
    }
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      final enrollment = await ref
          .read(courseRepositoryProvider)
          .enrollment(widget.courseId);
      if (enrollment == null) {
        throw ApiException(
          'Enroll in this course to take the quiz.',
          kind: ApiErrorKind.enrollForQuiz,
        );
      }
      final id = await ref
          .read(learningRepositoryProvider)
          .startAttempt(_quiz!.id, enrollment.id);
      if (!mounted) return;
      setState(() {
        _attemptId = id;
        _choices.clear();
        _text.clear();
        _stage = _Stage.answering;
      });
    } catch (e) {
      // e.g. "Maximum attempts reached"
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _answered(QuizQuestion q) => q.kind == QuestionKind.shortAnswer
      ? (_text[q.id] ?? '').trim().isNotEmpty
      : (_choices[q.id] ?? {}).isNotEmpty;

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final answers = <String, Object>{};
      for (final q in _questions) {
        if (!_answered(q)) continue; // unanswered counts as wrong
        answers[q.id] = switch (q.kind) {
          QuestionKind.shortAnswer => _text[q.id]!.trim(),
          QuestionKind.multiple => (_choices[q.id]!.toList()..sort()),
          _ => _choices[q.id]!.first,
        };
      }
      final r = await ref
          .read(learningRepositoryProvider)
          .submit(_attemptId!, answers);
      if (mounted) {
        setState(() {
          _result = r;
          _stage = _Stage.result;
        });
      }
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_quiz?.title ?? context.l10n.lessonTypeQuiz)),
    body: _loading
        ? const SkeletonList(count: 4, height: 80)
        : _error != null
        ? ErrorState(_error!, onRetry: _load)
        : switch (_stage) {
            _Stage.intro => _intro(),
            _Stage.answering => _answering(),
            _Stage.result => _resultView(),
          },
  );

  Widget _intro() {
    final q = _quiz!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${_questions.length} questions',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(context.l10n.passMark(q.passingScore)),
        Text(context.l10n.attemptsAllowed(q.maxAttempts)),
        if (q.timeLimitMinutes != null)
          Text(context.l10n.suggestedTime(q.timeLimitMinutes!)),
        if (_questions.any((x) => x.kind == QuestionKind.shortAnswer)) ...[
          const SizedBox(height: 8),
          Text(context.l10n.shortAnswerNote),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _start,
          child: Text(_busy ? context.l10n.starting : context.l10n.startQuiz),
        ),
      ],
    );
  }

  Widget _answering() {
    final unanswered = _questions.where((q) => !_answered(q)).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < _questions.length; i++) ...[
          Text(
            '${i + 1}. ${_questions[i].text}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (_questions[i].multi)
            Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(context.l10n.selectAllThatApply),
            ),
          if (_questions[i].kind == QuestionKind.shortAnswer)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextField(
                decoration: InputDecoration(labelText: context.l10n.yourAnswer),
                onChanged: (v) => setState(() => _text[_questions[i].id] = v),
              ),
            )
          else
            for (final o in _questions[i].options) _option(_questions[i], o),
          const SizedBox(height: 16),
        ],
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            _busy
                ? context.l10n.submitting
                : unanswered > 0
                ? context.l10n.submitUnanswered(unanswered)
                : context.l10n.submitAnswers,
          ),
        ),
      ],
    );
  }

  Widget _option(QuizQuestion q, QuizOption o) {
    final chosen = _choices[q.id]?.contains(o.index) ?? false;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        q.multi
            ? (chosen ? Icons.check_box : Icons.check_box_outline_blank)
            : (chosen
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked),
      ),
      title: Text(o.text),
      onTap: () => setState(() {
        final s = _choices.putIfAbsent(q.id, () => <int>{});
        if (q.multi) {
          chosen ? s.remove(o.index) : s.add(o.index);
        } else {
          s
            ..clear()
            ..add(o.index);
        }
      }),
    );
  }

  Widget _resultView() {
    final r = _result!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Text(
            '${r.percentage}%',
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        Center(
          child: Text(
            r.passed
                ? context.l10n.passedMark(_quiz!.passingScore)
                : context.l10n.notPassedMark(_quiz!.passingScore),
          ),
        ),
        Center(child: Text(context.l10n.pointsOf(r.score, r.maxScore))),
        const SizedBox(height: 20),
        if (r.passed && widget.onPassed != null)
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onPassed!();
            },
            child: Text(context.l10n.continueLabel),
          ),
        OutlinedButton(
          onPressed: () => setState(() => _stage = _Stage.intro),
          child: Text(context.l10n.tryAgain),
        ),
        const SizedBox(height: 16),
        for (final q in r.questions)
          Card(
            child: ListTile(
              leading: Icon(
                q.isCorrect == true
                    ? Icons.check_circle
                    : Icons.cancel_outlined,
                color: q.isCorrect == true ? Colors.green : Colors.redAccent,
              ),
              title: Text(q.text),
              subtitle: q.explanation == null ? null : Text(q.explanation!),
            ),
          ),
      ],
    );
  }
}
