import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/providers.dart';
import 'learning_models.dart';

class LearningRepository {
  LearningRepository(this._api);
  final ApiClient _api;

  /// Modules, their lessons and my progress. Three kinds of calls today
  /// (backend item B8 would make this one call).
  Future<CourseOutline> outline(String courseId) async {
    final mods = asObjectList(await _api.get('/courses/$courseId/modules'));
    final progress = _api.get('/learning/progress/me');
    final lists = await Future.wait([
      for (final m in mods) _api.get('/modules/${m['id']}/lessons'),
    ]);
    final done = parseCompleted(asObjectList(await progress));
    return CourseOutline([
      for (var i = 0; i < mods.length; i++)
        OutlineModule(
          mods[i]['id'] as String,
          (mods[i]['title'] as String?) ?? 'Module ${i + 1}',
          asObjectList(lists[i]).map(LessonItem.fromJson).toList(),
        ),
    ], done);
  }

  Future<LessonDetail> lesson(String id) async => LessonDetail.fromJson(
    await _api.get('/lessons/$id') as Map<String, dynamic>,
  );

  /// Generates (or returns the stored) summary right away. Limit: 5
  /// generations a day per learner; the server answers 429 beyond that, and
  /// 400 for quiz/code lessons or lessons with too little text.
  Future<SummaryResult> requestSummary(String lessonId) async =>
      SummaryResult.fromJson(
        await _api.post('/lessons/$lessonId/summary/request')
            as Map<String, dynamic>,
      );

  Future<void> start(String lessonId) =>
      _api.post('/learning/progress/lesson/$lessonId/start');

  /// `courseId` is effectively required: without it the server saves the
  /// lesson as completed and then fails with 404 while updating course
  /// progress.
  Future<void> complete(String lessonId, String courseId) => _api.post(
    '/learning/progress/lesson/$lessonId/complete',
    query: {'courseId': courseId},
  );

  Future<List<ContinueItem>> continueLearning() async =>
      asObjectList(await _api.get('/learning/continue-learning'))
          .map(ContinueItem.fromJson)
          .toList();

  // ---- quizzes (/assessment/**) ----

  Future<List<QuizInfo>> quizzesForLesson(String lessonId) async =>
      asObjectList(await _api.get('/assessment/quizzes/lesson/$lessonId'))
          .map(QuizInfo.fromJson)
          .toList();

  Future<List<QuizQuestion>> questions(String quizId) async =>
      asObjectList(await _api.get('/assessment/quizzes/$quizId/questions'))
          .map(QuizQuestion.fromJson)
          .toList();

  /// Each call uses one of the quiz's attempts (default maximum 7), so call it
  /// only when the learner actually starts. `enrollmentId` is required.
  Future<String> startAttempt(String quizId, String enrollmentId) async {
    final d = await _api.post(
      '/assessment/quizzes/$quizId/attempts',
      query: {'enrollmentId': enrollmentId},
    );
    return (d as Map)['id'] as String;
  }

  /// All of my attempts at one quiz (a plain array), newest last as stored.
  Future<List<QuizAttemptSummary>> attempts(String quizId) async =>
      asObjectList(
        await _api.get('/assessment/attempts/me', query: {'quizId': quizId}),
      ).map(QuizAttemptSummary.fromJson).toList();

  /// One attempt with per-question feedback.
  Future<QuizResult> attemptDetail(String attemptId) async =>
      QuizResult.fromJson(
        await _api.get('/assessment/attempts/$attemptId')
            as Map<String, dynamic>,
      );

  /// [answers]: questionId to int (single, true-false), a list of ints (multiple)
  /// or String (short answer). Numbers must be JSON numbers, not strings.
  Future<QuizResult> submit(
    String attemptId,
    Map<String, Object> answers,
  ) async => QuizResult.fromJson(
    await _api.post(
      '/assessment/attempts/$attemptId/submit',
      body: {'answers': answers},
    ) as Map<String, dynamic>,
  );
}

final learningRepositoryProvider = Provider<LearningRepository>(
  (ref) => LearningRepository(ref.watch(apiClientProvider)),
);

final outlineProvider = FutureProvider.family<CourseOutline, String>(
  (ref, courseId) => ref.watch(learningRepositoryProvider).outline(courseId),
);

final continueLearningProvider = FutureProvider<List<ContinueItem>>(
  (ref) => ref.watch(learningRepositoryProvider).continueLearning(),
);

final lessonProvider = FutureProvider.family<LessonDetail, String>(
  (ref, id) => ref.watch(learningRepositoryProvider).lesson(id),
);
