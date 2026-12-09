import 'dart:convert';

import 'package:devflow_academy/app.dart';
import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/paging.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/courses/course_models.dart';
import 'package:devflow_academy/features/courses/course_repository.dart';
import 'package:devflow_academy/features/courses/course_screens.dart';
import 'package:devflow_academy/shared/nav.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter, status;

Map<String, dynamic> course(int i) => {
  'id': 'c$i',
  'title': 'Course $i',
  'slug': 'course-$i',
  'isFree': true,
};

ResponseBody page(int n, {required int from, required bool last}) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'data': {
          'content': [for (var i = from; i < from + n; i++) course(i)],
          'page': 0,
          'size': n,
          'last': last,
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

Future<ProviderContainer> container(FakeAdapter a) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
      apiClientProvider.overrideWith(
        (ref) => ApiClient(
          baseUrl: 'https://x',
          tokens: ref.watch(tokenStoreProvider),
          adapter: a,
        ),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('paging', () {
    test('parsePage reads `last`; a bare list is one last page', () {
      final r = parsePage({
        'content': [course(1)],
        'last': false,
      }, Course.fromJson);
      expect((r.items.length, r.last), (1, false));
      expect(parsePage([course(1), course(2)], Course.fromJson).last, isTrue);
    });

    test(
      'loads page 0, then appends page 1, then stops at the last page',
      () async {
        final pages = <int>[];
        final a = FakeAdapter((o) {
          final p = o.queryParameters['page'] as int;
          pages.add(p);
          return page(2, from: p * 2, last: p == 1);
        });
        final c = await container(a);
        const q = CourseQuery();
        final provider = coursesPagedProvider(q);
        await c.read(provider.future);
        expect(c.read(provider).value!.items.length, 2);

        await c.read(provider.notifier).loadMore();
        expect(c.read(provider).value!.items.map((x) => x.id), [
          'c0',
          'c1',
          'c2',
          'c3',
        ]);
        expect(c.read(provider).value!.last, isTrue);

        await c.read(provider.notifier).loadMore(); // already last: no request
        expect(pages, [0, 1]);
      },
    );

    test('a failed next page keeps the list and allows a retry', () async {
      var fail = true;
      final a = FakeAdapter((o) {
        final p = o.queryParameters['page'] as int;
        if (p == 1 && fail) return status(500);
        return page(2, from: p * 2, last: p == 1);
      });
      final c = await container(a);
      final provider = coursesPagedProvider(const CourseQuery());
      await c.read(provider.future);
      await c.read(provider.notifier).loadMore();
      var s = c.read(provider).value!;
      expect(s.items.length, 2, reason: 'first page must stay on screen');
      expect(s.moreError, isNotNull);
      expect(s.loadingMore, isFalse);

      fail = false;
      await c.read(provider.notifier).loadMore();
      s = c.read(provider).value!;
      expect(s.items.length, 4);
      expect(s.moreError, isNull);
    });

    test(
      'search ignores the category in the request, like the server',
      () async {
        final a = FakeAdapter((o) => page(1, from: 0, last: true));
        final c = await container(a);
        await c.read(
          coursesPagedProvider(const CourseQuery(search: 'java', category: 'X'))
              .future,
        );
        expect(
          a.requests.single.queryParameters.containsKey('category'),
          isFalse,
        );
        expect(a.requests.single.queryParameters['search'], 'java');
      },
    );
  });

  group('navigation', () {
    test(
      'safeReturnPath only allows in-app paths and never the auth screens',
      () {
        expect(safeReturnPath('/course/x'), '/course/x');
        expect(safeReturnPath(null), '/');
        expect(safeReturnPath('https://evil.example'), '/');
        expect(safeReturnPath('//evil.example'), '/');
        expect(safeReturnPath('/login?from=/x'), '/');
        expect(safeReturnPath('/register'), '/');
      },
    );
  });

  group('theme', () {
    test('theme mode is remembered', () async {
      final c = await container(FakeAdapter((_) => status(200)));
      expect(c.read(themeModeProvider), ThemeMode.system);
      await c.read(themeModeProvider.notifier).set(ThemeMode.dark);
      expect(c.read(themeModeProvider), ThemeMode.dark);
      expect(c.read(sharedPrefsProvider).getString(themeModeKey), 'dark');
    });
  });

  group('screens', () {
    Future<void> pumpExplore(
      WidgetTester t,
      FakeAdapter a, {
      double scale = 1,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
            apiClientProvider.overrideWith(
              (ref) => ApiClient(
                baseUrl: 'https://x',
                tokens: MemoryTokenStore(),
                adapter: a,
              ),
            ),
          ],
          child: MaterialApp(
            builder: (c, w) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: w!,
            ),
            home: const ExploreScreen(),
          ),
        ),
      );
    }

    testWidgets('shows a skeleton, then courses', (t) async {
      final a = FakeAdapter(
        (o) => o.path == '/courses/categories'
            ? ResponseBody.fromString(
                '{"success":true,"data":["Web"]}',
                200,
                headers: {
                  Headers.contentTypeHeader: ['application/json'],
                },
              )
            : page(3, from: 1, last: true),
      );
      await pumpExplore(t, a);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('Course 1'), findsOneWidget);
      expect(find.text('Web'), findsOneWidget);
    });

    testWidgets('empty result offers Clear search', (t) async {
      final a = FakeAdapter(
        (o) => o.path == '/courses/categories'
            ? ResponseBody.fromString(
                '{"success":true,"data":[]}',
                200,
                headers: {
                  Headers.contentTypeHeader: ['application/json'],
                },
              )
            : page(0, from: 0, last: true),
      );
      await pumpExplore(t, a);
      await t.pumpAndSettle();
      expect(find.text('No courses match your search.'), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);
    });

    testWidgets('a failure shows the message and Try again recovers', (
      t,
    ) async {
      var fail = true;
      final a = FakeAdapter((o) {
        if (o.path == '/courses/categories') {
          return ResponseBody.fromString(
            '{"success":true,"data":[]}',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        }
        return fail
            ? status(500, {'success': false, 'message': 'Server is busy'})
            : page(1, from: 7, last: true);
      });
      await pumpExplore(t, a);
      await t.pumpAndSettle();
      expect(find.text('Server is busy'), findsOneWidget);
      fail = false;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Course 7'), findsOneWidget);
    });

    testWidgets('layout survives 200% text size', (t) async {
      final a = FakeAdapter(
        (o) => o.path == '/courses/categories'
            ? ResponseBody.fromString(
                '{"success":true,"data":["Programming","Web Development"]}',
                200,
                headers: {
                  Headers.contentTypeHeader: ['application/json'],
                },
              )
            : page(3, from: 1, last: true),
      );
      await pumpExplore(t, a, scale: 2.0);
      await t.pumpAndSettle();
      expect(find.text('Course 1'), findsOneWidget);
      expect(
        t.takeException(),
        isNull,
        reason: 'no overflow errors at 2x text',
      );
    });
  });

  testWidgets('sign-in returns the user to where they were', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = FakeAdapter((o) {
      if (o.path == '/auth/login') {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'data': {
              'accessToken': 'a',
              'refreshToken': 'r',
              'tokenType': 'Bearer',
              'id': 'u1',
              'email': 'asha@example.com',
              'firstName': 'Asha',
              'lastName': 'Rao',
              'role': 'USER',
              'avatarUrl': null,
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      }
      return status(404, {'success': false, 'message': 'x'});
    });
    final tokens = MemoryTokenStore();
    final container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        tokenStoreProvider.overrideWithValue(tokens),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(baseUrl: 'https://x', tokens: tokens, adapter: a),
        ),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const DevFlowApp(),
      ),
    );
    await t.pumpAndSettle();

    container.read(routerProvider).go('/login?from=%2Fexplore');
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'asha@example.com',
    );
    await t.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret123',
    );
    await t.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await t.pumpAndSettle();

    final loc = container
        .read(routerProvider)
        .routeInformationProvider
        .value
        .uri
        .path;
    expect(loc, '/explore');
  });

  testWidgets('an expired session shows a notice with a Sign in action', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarded_v1': true});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(
            baseUrl: 'https://x',
            tokens: MemoryTokenStore(),
            adapter: FakeAdapter((_) => status(404)),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const DevFlowApp(),
      ),
    );
    await t.pumpAndSettle();
    container.read(sessionExpiredNoticeProvider.notifier).state = true;
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(
      find.text('Your session expired. Please sign in again.'),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsWidgets);
    expect(
      container.read(sessionExpiredNoticeProvider),
      isFalse,
      reason: 'notice is one-time',
    );
  });
}
