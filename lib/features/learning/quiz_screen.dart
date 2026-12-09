import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
  int _index = 0;
  List<QuizAttemptSummary> _attempts = const [];

  /// True while looking at an old attempt (no Continue button then).
  bool _past = false;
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
      final past = await _loadAttempts(quizzes.first.id);
      if (!mounted) return;
      setState(() {
        _quiz = quizzes.first;
        _questions = qs;
        _attempts = past;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => (_error = e, _loading = false));
    }
  }

  /// History is a nice-to-have: if it cannot be loaded the quiz still works.
  Future<List<QuizAttemptSummary>> _loadAttempts(String quizId) async {
    try {
      return await ref.read(learningRepositoryProvider).attempts(quizId);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _openAttempt(QuizAttemptSummary a) async {
    setState(() => _busy = true);
    try {
      final r = await ref.read(learningRepositoryProvider).attemptDetail(a.id);
      if (!mounted) return;
      setState(() {
        _result = r;
        _past = true;
        _stage = _Stage.result;
      });
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Every stored attempt counts, submitted or not (server rule).
  int get _used => _attempts.length;
  bool get _noneLeft => _quiz != null && _used >= _quiz!.maxAttempts;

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
        _index = 0;
        _past = false;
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
      final past = await _loadAttempts(_quiz!.id);
      if (mounted) {
        setState(() {
          _result = r;
          _attempts = past;
          _past = false;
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
        Text(context.l10n.attemptsUsedOf(_used, q.maxAttempts)),
        if (q.timeLimitMinutes != null)
          Text(context.l10n.suggestedTime(q.timeLimitMinutes!)),
        if (_questions.any((x) => x.kind == QuestionKind.shortAnswer)) ...[
          const SizedBox(height: 8),
          Text(context.l10n.shortAnswerNote),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy || _noneLeft ? null : _start,
          child: Text(
            _busy
                ? context.l10n.starting
                : _noneLeft
                ? context.l10n.noAttemptsLeft
                : context.l10n.startQuiz,
          ),
        ),
        if (_attempts.any((a) => a.submitted)) ...[
          const SizedBox(height: 24),
          Text(
            context.l10n.yourAttempts,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final a in _attempts.where((a) => a.submitted).toList().reversed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                a.passed ? Icons.check_circle : Icons.cancel_outlined,
                color: a.passed ? Colors.green : Colors.redAccent,
              ),
              title: Text(
                '${a.percentage}% · '
                '${a.passed ? context.l10n.attemptPassed : context.l10n.attemptFailed}',
              ),
              subtitle: a.submittedAt == null
                  ? null
                  : Text(DateFormat.yMMMd().add_jm().format(a.submittedAt!)),
              trailing: const Icon(Icons.chevron_right),
              onTap: _busy ? null : () => _openAttempt(a),
            ),
        ],
      ],
    );
  }

  Widget _answering() {
    final total = _questions.length;
    final q = _questions[_index];
    final last = _index == total - 1;
    final unanswered = _questions.where((x) => !_answered(x)).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.l10n.questionNOfTotal(_index + 1, total),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (_index + 1) / total),
        const SizedBox(height: 20),
        Text(q.text, style: Theme.of(context).textTheme.titleMedium),
        if (q.multi)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(context.l10n.selectAllThatApply),
          ),
        const SizedBox(height: 8),
        if (q.kind == QuestionKind.shortAnswer)
          TextFormField(
            key: ValueKey(q.id),
            initialValue: _text[q.id],
            decoration: InputDecoration(labelText: context.l10n.yourAnswer),
            onChanged: (v) => setState(() => _text[q.id] = v),
          )
        else
          for (final o in q.options) _option(q, o),
        const SizedBox(height: 20),
        Row(
          children: [
            if (_index > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => setState(() => _index--),
                  child: Text(context.l10n.previous),
                ),
              ),
            if (_index > 0) const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _busy
                    ? null
                    : last
                    ? _submit
                    : () => setState(() => _index++),
                child: Text(
                  last
                      ? (_busy
                            ? context.l10n.submitting
                            : unanswered > 0
                            ? context.l10n.submitUnanswered(unanswered)
                            : context.l10n.submitAnswers)
                      : context.l10n.nextQuestion,
                ),
              ),
            ),
          ],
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
        if (!_past && r.passed && widget.onPassed != null)
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onPassed!();
            },
            child: Text(context.l10n.continueLabel),
          ),
        OutlinedButton(
          onPressed: () => setState(() => _stage = _Stage.intro),
          child: Text(
            _past ? context.l10n.backToAttempts : context.l10n.tryAgain,
          ),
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
              subtitle: _reviewText(q),
            ),
          ),
      ],
    );
  }

  /// Your answer and the correct one (only when the server sent options).
  Widget? _reviewText(QuestionResult q) {
    final lines = <String>[
      if (q.isCorrect == null)
        context.l10n.notAnswered
      else if (q.yourAnswer != null)
        context.l10n.yourAnswerIs(q.yourAnswer!),
      if (q.isCorrect != true && q.correctAnswers.isNotEmpty)
        context.l10n.correctAnswerIs(q.correctAnswers.join(', ')),
      if (q.explanation != null) q.explanation!,
    ];
    return lines.isEmpty
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final l in lines) Text(l)],
          );
  }
}
