import 'dart:convert';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/core/theme.dart';
import 'package:devflow_academy/features/courses/course_filter.dart';
import 'package:devflow_academy/features/courses/course_models.dart';
import 'package:devflow_academy/features/courses/course_screens.dart';
import 'package:devflow_academy/features/courses/saved_courses.dart';
import 'package:devflow_academy/features/courses/saved_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter;

ResponseBody _ok(Object? data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'message': 'Success', 'data': data}),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Map<String, Object?> _c(
  String id,
  String title, {
  bool free = false,
  num price = 999,
  String level = 'BEGINNER',
  double rating = 4.0,
  int learners = 10,
  String category = 'Mobile',
}) => {
  'id': id,
  'title': title,
  'slug': id,
  'isFree': free,
  'price': free ? 0 : price,
  'difficultyLevel': level,
  'averageRating': rating,
  'enrolledCount': learners,
  'category': category,
};

final _courses = [
  _c('c1', 'Alpha Free', free: true, rating: 3.5, learners: 500),
  _c(
    'c2',
    'Beta Paid',
    price: 2999,
    level: 'INTERMEDIATE',
    rating: 4.8,
    learners: 50,
  ),
  _c(
    'c3',
    'Gamma Paid',
    price: 499,
    level: 'ADVANCED',
    rating: 4.2,
    learners: 900,
  ),
];

ResponseBody _backend(RequestOptions o) {
  final p = o.path;
  if (p == '/users/me') {
    return _ok({
      'id': 'u1',
      'email': 'a@b.com',
      'firstName': 'A',
      'lastName': 'B',
      'role': 'USER',
    });
  }
  if (p == '/courses') {
    return _ok({'content': _courses, 'last': true});
  }
  if (p == '/courses/categories') return _ok(['Mobile']);
  if (p == '/courses/c1') return _ok(_courses[0]);
  if (p == '/courses/c1/modules') return _ok([]);
  if (p == '/learning/enrollments') {
    return _ok({
      'content': [
        {
          'id': 'e1',
          'courseId': 'c1',
          'title': 'Finished course',
          'progressPercentage': 100,
          'status': 'COMPLETED',
        },
        {
          'id': 'e2',
          'courseId': 'c2',
          'title': 'Ongoing course',
          'progressPercentage': 40,
          'status': 'ACTIVE',
        },
      ],
      'last': true,
    });
  }
  return ResponseBody.fromString('{}', 404);
}

Future<ProviderContainer> _pump(WidgetTester t, Widget screen) async {
  final prefs = await SharedPreferences.getInstance();
  final tokens = MemoryTokenStore()..write(const Tokens('a', 'r'));
  late ProviderContainer container;
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        tokenStoreProvider.overrideWithValue(tokens),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(
            baseUrl: 'https://x/api/v1',
            tokens: tokens,
            adapter: FakeAdapter(_backend),
          ),
        ),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          container = ProviderScope.containerOf(context);
          return MaterialApp.router(
            theme: buildTheme(Brightness.light),
            routerConfig: GoRouter(
              routes: [GoRoute(path: '/', builder: (_, _) => screen)],
            ),
          );
        },
      ),
    ),
  );
  await t.pumpAndSettle();
  return container;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('CourseFilter', () {
    final all = [for (final j in _courses) Course.fromJson(j.cast())];
    List<String> ids(CourseFilter f) => [for (final c in f.apply(all)) c.id];

    test('default keeps everything in the original order', () {
      expect(const CourseFilter().isActive, isFalse);
      expect(ids(const CourseFilter()), ['c1', 'c2', 'c3']);
    });
    test('price and level narrow the list', () {
      expect(ids(const CourseFilter(price: PriceFilter.free)), ['c1']);
      expect(ids(const CourseFilter(price: PriceFilter.paid)), ['c2', 'c3']);
      expect(ids(const CourseFilter(levels: {'ADVANCED'})), ['c3']);
      expect(
        ids(const CourseFilter(price: PriceFilter.free, levels: {'ADVANCED'})),
        isEmpty,
      );
    });
    test('sorting', () {
      expect(ids(const CourseFilter(sort: CourseSort.topRated)), [
        'c2',
        'c3',
        'c1',
      ]);
      expect(ids(const CourseFilter(sort: CourseSort.popular)), [
        'c3',
        'c1',
        'c2',
      ]);
      expect(ids(const CourseFilter(sort: CourseSort.priceLow)), [
        'c1',
        'c3',
        'c2',
      ]);
      expect(ids(const CourseFilter(sort: CourseSort.priceHigh)), [
        'c2',
        'c3',
        'c1',
      ]);
    });
    test('activeCount counts the controls that are set', () {
      expect(
        const CourseFilter(
          price: PriceFilter.free,
          sort: CourseSort.popular,
        ).activeCount,
        2,
      );
    });
  });

  test('saved courses toggle and survive a restart', () async {
    final prefs = await SharedPreferences.getInstance();
    ProviderContainer make() => ProviderContainer(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    );
    final course = Course.fromJson(_courses[1].cast());
    final a = make();
    await a.read(savedCoursesProvider.notifier).toggle(course);
    expect(a.read(savedCoursesProvider).single.title, 'Beta Paid');

    final b = make(); // a new app start reads the stored list
    expect(b.read(savedCoursesProvider).single.id, 'c2');
    expect(b.read(savedCoursesProvider).single.effectivePrice, 2999);

    await b.read(savedCoursesProvider.notifier).toggle(course);
    expect(make().read(savedCoursesProvider), isEmpty);
  });

  testWidgets('Explore: filter sheet narrows to free courses', (t) async {
    await _pump(t, const ExploreScreen());
    expect(find.text('Beta Paid'), findsOneWidget);

    await t.tap(find.byTooltip('Filter and sort'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, 'Free'));
    await t.pump();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();

    expect(find.text('Alpha Free'), findsOneWidget);
    expect(find.text('Beta Paid'), findsNothing);
    await _end(t);
  });

  testWidgets('My learning: tabs split completed from in progress', (t) async {
    await _pump(t, const MyLearningScreen());
    expect(find.text('Finished course'), findsOneWidget);
    expect(find.text('Ongoing course'), findsOneWidget);

    await t.tap(find.text('Completed'));
    await t.pumpAndSettle();
    expect(find.text('Finished course'), findsOneWidget);
    expect(find.text('Ongoing course'), findsNothing);

    await t.tap(find.text('In progress'));
    await t.pumpAndSettle();
    expect(find.text('Finished course'), findsNothing);
    expect(find.text('Ongoing course'), findsOneWidget);
    await _end(t);
  });

  testWidgets('course page: related courses and save bookmark', (t) async {
    final c = await _pump(t, const CourseDetailScreen('c1'));
    expect(find.text('More in Mobile'), findsOneWidget);
    expect(
      find.text('Beta Paid'),
      findsOneWidget,
    ); // other course, same category
    expect(find.text('Alpha Free'), findsOneWidget); // this one is the title

    await t.tap(find.byTooltip('Save course'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Remove from saved'), findsOneWidget);
    expect(c.read(savedCoursesProvider).single.id, 'c1');
    await _end(t);
  });

  testWidgets('saved screen lists bookmarks and explains the empty state', (
    t,
  ) async {
    await _pump(t, const SavedCoursesScreen());
    expect(find.textContaining('Nothing saved yet'), findsOneWidget);
    await _end(t);
  });
}
