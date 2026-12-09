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
      await _api.get('/lessons/$id') as Map<String, dynamic>);

  /// Ask for an AI summary when the lesson has none. The server limits how
  /// many AI requests a learner may make per day and answers 429 beyond that.
  Future<void> requestSummary(String lessonId) =>
      _api.post('/lessons/$lessonId/summary/request');

  Future<void> start(String lessonId) =>
      _api.post('/learning/progress/lesson/$lessonId/start');

  Future<void> complete(String lessonId) =>
      _api.post('/learning/progress/lesson/$lessonId/complete');

  // ---- quizzes (/assessment/**) ----

  Future<List<QuizInfo>> quizzesForLesson(String lessonId) async =>
      asObjectList(await _api.get('/assessment/quizzes/lesson/$lessonId'))
          .map(QuizInfo.fromJson)
          .toList();

  Future<String> startAttempt(String quizId) async {
    final d = await _api.post('/assessment/quizzes/$quizId/attempts');
    return (d as Map)['id'] as String;
  }

  Future<List<QuizQuestion>> questions(String quizId) async =>
      asObjectList(await _api.get('/assessment/quizzes/$quizId/questions'))
          .map(QuizQuestion.fromJson)
          .toList();

  /// [answers]: questionId -> selected option ids.
  Future<QuizResult> submit(
      String attemptId, Map<String, Set<String>> answers) async {
    final d = await _api.post('/assessment/attempts/$attemptId/submit', body: {
      'answers': [
        for (final e in answers.entries)
          {'questionId': e.key, 'selectedOptionIds': e.value.toList()},
      ],
    });
    if (d is Map<String, dynamic> && _looksLikeResult(d)) {
      return QuizResult.fromJson(d);
    }
    return QuizResult.fromJson(await _api
        .get('/assessment/attempts/$attemptId') as Map<String, dynamic>);
  }

  static bool _looksLikeResult(Map<String, dynamic> d) =>
      d.containsKey('score') || d.containsKey('percentage');
}

final learningRepositoryProvider = Provider<LearningRepository>(
    (ref) => LearningRepository(ref.watch(apiClientProvider)));

final outlineProvider = FutureProvider.family<CourseOutline, String>(
    (ref, courseId) => ref.watch(learningRepositoryProvider).outline(courseId));

final lessonProvider = FutureProvider.family<LessonDetail, String>(
    (ref, id) => ref.watch(learningRepositoryProvider).lesson(id));
