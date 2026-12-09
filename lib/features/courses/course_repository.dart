import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/paging.dart';
import '../../core/providers.dart';
import 'course_models.dart';

class CourseRepository {
  CourseRepository(this._api);
  final ApiClient _api;

  Future<List<Course>> list(
    CourseQuery q, {
    int page = 0,
    int size = 20,
  }) async {
    final d = await _api.get(
      '/courses',
      query: {
        'page': page,
        'size': size,
        if (q.search.isNotEmpty) 'search': q.search,
        if (q.category != null) 'category': q.category,
      },
    );
    return asObjectList(d).map(Course.fromJson).toList();
  }

  Future<PageResult<Course>> listPaged(CourseQuery q, int page) async =>
      parsePage(
        await _api.get(
          '/courses',
          query: {
            'page': page,
            'size': 20,
            if (q.search.isNotEmpty) 'search': q.search,
            if (q.category != null && q.search.isEmpty) 'category': q.category,
          },
        ),
        Course.fromJson,
      );

  Future<PageResult<Enrollment>> enrollmentsPage(int page) async => parsePage(
    await _api.get(
      '/learning/enrollments',
      query: {'page': page, 'size': 20, 'sort': 'last_accessed'},
    ),
    Enrollment.fromJson,
  );

  Future<Course> get(String idOrSlug) async => Course.fromJson(
    await _api.get('/courses/$idOrSlug') as Map<String, dynamic>,
  );

  Future<List<String>> categories() async {
    final d = await _api.get('/courses/categories');
    return (d as List).map((e) => e is Map ? '${e['name']}' : '$e').toList();
  }

  Future<List<CourseModule>> modules(String courseId) async =>
      asObjectList(await _api.get('/courses/$courseId/modules'))
          .map(CourseModule.fromJson)
          .toList();

  /// My enrolment for one course, or null when not enrolled (the server
  /// answers 404, which is how to ask "do I own this?").
  Future<Enrollment?> enrollment(String courseId) async {
    try {
      return Enrollment.fromJson(
        await _api.get('/enrollments/courses/$courseId')
            as Map<String, dynamic>,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Free courses only; paid ones go through payments.
  Future<void> enrollFree(String courseId) =>
      _api.post('/enrollments', query: {'courseId': courseId});
}

final courseRepositoryProvider = Provider<CourseRepository>(
  (ref) => CourseRepository(ref.watch(apiClientProvider)),
);

final coursesProvider = FutureProvider.family<List<Course>, CourseQuery>(
  (ref, q) => ref.watch(courseRepositoryProvider).list(q),
);

final categoriesProvider = FutureProvider<List<String>>(
  (ref) => ref.watch(courseRepositoryProvider).categories(),
);

final courseProvider = FutureProvider.family<Course, String>(
  (ref, id) => ref.watch(courseRepositoryProvider).get(id),
);

final modulesProvider = FutureProvider.family<List<CourseModule>, String>(
  (ref, id) => ref.watch(courseRepositoryProvider).modules(id),
);

class CoursesPaged extends PagedNotifier<Course> {
  CoursesPaged(this.query);
  final CourseQuery query;
  @override
  Future<PageResult<Course>> fetchPage(int page) =>
      ref.read(courseRepositoryProvider).listPaged(query, page);
}

final coursesPagedProvider =
    AsyncNotifierProvider.family<CoursesPaged, PagedState<Course>, CourseQuery>(
      CoursesPaged.new,
    );

class EnrollmentsPaged extends PagedNotifier<Enrollment> {
  @override
  Future<PageResult<Enrollment>> fetchPage(int page) =>
      ref.read(courseRepositoryProvider).enrollmentsPage(page);
}

/// My courses, newest activity first, 20 at a time.
final myEnrollmentsProvider =
    AsyncNotifierProvider<EnrollmentsPaged, PagedState<Enrollment>>(
      EnrollmentsPaged.new,
    );

final enrollmentProvider = FutureProvider.family<Enrollment?, String>(
  (ref, courseId) => ref.watch(courseRepositoryProvider).enrollment(courseId),
);
