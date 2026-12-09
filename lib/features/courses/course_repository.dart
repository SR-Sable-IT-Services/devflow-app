import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/providers.dart';
import 'course_models.dart';

class CourseRepository {
  CourseRepository(this._api);
  final ApiClient _api;

  Future<List<Course>> list(CourseQuery q, {int page = 0, int size = 20}) async {
    final d = await _api.get('/courses', query: {
      'page': page,
      'size': size,
      if (q.search.isNotEmpty) 'search': q.search,
      if (q.category != null) 'category': q.category,
    });
    return asObjectList(d).map(Course.fromJson).toList();
  }

  Future<Course> get(String idOrSlug) async =>
      Course.fromJson(await _api.get('/courses/$idOrSlug') as Map<String, dynamic>);

  Future<List<String>> categories() async {
    final d = await _api.get('/courses/categories');
    return (d as List).map((e) => e is Map ? '${e['name']}' : '$e').toList();
  }

  Future<List<CourseModule>> modules(String courseId) async =>
      asObjectList(await _api.get('/courses/$courseId/modules'))
          .map(CourseModule.fromJson)
          .toList();

  Future<List<Enrollment>> myEnrollments() async =>
      asObjectList(await _api.get('/enrollments'))
          .map(Enrollment.fromJson)
          .toList();

  /// Free courses only; paid ones go through payments.
  Future<void> enrollFree(String courseId) =>
      _api.post('/enrollments', query: {'courseId': courseId});
}

final courseRepositoryProvider = Provider<CourseRepository>(
    (ref) => CourseRepository(ref.watch(apiClientProvider)));

final coursesProvider =
    FutureProvider.family<List<Course>, CourseQuery>((ref, q) =>
        ref.watch(courseRepositoryProvider).list(q));

final categoriesProvider = FutureProvider<List<String>>(
    (ref) => ref.watch(courseRepositoryProvider).categories());

final courseProvider = FutureProvider.family<Course, String>(
    (ref, id) => ref.watch(courseRepositoryProvider).get(id));

final modulesProvider = FutureProvider.family<List<CourseModule>, String>(
    (ref, id) => ref.watch(courseRepositoryProvider).modules(id));

final myEnrollmentsProvider = FutureProvider<List<Enrollment>>(
    (ref) => ref.watch(courseRepositoryProvider).myEnrollments());
