import 'dart:convert';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/courses/course_card.dart';
import 'package:devflow_academy/features/courses/course_screens.dart';
import 'package:devflow_academy/shared/adaptive_grid.dart';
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

ResponseBody _backend(RequestOptions o) {
  if (o.path == '/courses/categories') return _ok(['Web']);
  if (o.path == '/courses') {
    return _ok({
      'content': [
        for (var i = 1; i <= 5; i++)
          {
            'id': 'c$i',
            'title': i == 2
                ? 'A much longer course title that needs two full lines to read'
                : 'Course $i',
            'slug': 'course-$i',
            'isFree': i.isEven,
            'price': 499,
          },
      ],
      'page': 0,
      'size': 5,
      'last': true,
    });
  }
  return _ok(<Object>[]);
}

void main() {
  test('columns grow with the available width', () {
    expect(columnsFor(320), 1);
    expect(columnsFor(599), 1);
    expect(columnsFor(600), 2);
    expect(columnsFor(959), 2);
    expect(columnsFor(960), 3);
  });

  testWidgets('rows keep the column width when the last row is short', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: gridRows([
                for (var i = 0; i < 5; i++) Card(child: Text('item $i')),
              ], 3),
            ),
          ),
        ),
      ),
    );
    final widths = {
      for (var i = 0; i < 5; i++) t.getSize(find.text('item $i')).width,
    };
    expect(widths.length, 1); // 5th item is not stretched across the row
    expect(
      t.getTopLeft(find.text('item 3')).dy,
      isNot(t.getTopLeft(find.text('item 0')).dy),
    );
    expect(
      t.getTopLeft(find.text('item 2')).dy,
      t.getTopLeft(find.text('item 0')).dy,
    );
  });

  group('Explore on different screens', () {
    Future<void> pump(WidgetTester t, double width, {double text = 1}) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tokens = MemoryTokenStore();
      t.view.physicalSize = Size(width, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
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
          child: MaterialApp.router(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(text)),
              child: child!,
            ),
            routerConfig: GoRouter(
              routes: [
                GoRoute(path: '/', builder: (_, _) => const ExploreScreen()),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    double dy(WidgetTester t, String title) =>
        t.getTopLeft(find.text(title)).dy;
    double dx(WidgetTester t, String title) =>
        t.getTopLeft(find.text(title)).dx;

    testWidgets('phone: one column', (t) async {
      await pump(t, 400);
      expect(find.byType(CourseCard), findsNWidgets(5));
      expect(dx(t, 'Course 1'), dx(t, 'Course 3'));
      expect(dy(t, 'Course 3'), greaterThan(dy(t, 'Course 1')));
    });

    testWidgets('tablet: two columns, neighbours level', (t) async {
      await pump(t, 800);
      // Course 1 and the long-titled Course 2 share a row...
      final row1 = t.getRect(find.byType(CourseCard).at(0));
      final row2 = t.getRect(find.byType(CourseCard).at(1));
      expect(row1.top, row2.top);
      expect(row1.height, row2.height); // ...and stay the same height
      expect(row2.left, greaterThan(row1.right - 1));
      expect(t.takeException(), isNull);
    });

    testWidgets('wide tablet: three columns', (t) async {
      await pump(t, 1100);
      final tops = {
        for (var i = 0; i < 3; i++)
          t.getRect(find.byType(CourseCard).at(i)).top,
      };
      expect(tops.length, 1);
    });

    testWidgets('large text in a grid does not overflow', (t) async {
      await pump(t, 800, text: 2);
      expect(t.takeException(), isNull);
      expect(find.byType(CourseCard), findsNWidgets(5));
    });
  });
}
