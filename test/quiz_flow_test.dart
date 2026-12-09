import 'dart:convert';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/core/theme.dart';
import 'package:devflow_academy/features/learning/player_screens.dart';
import 'package:devflow_academy/features/learning/quiz_screen.dart';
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

/// [maxAttempts] and the stored attempts are parameters so each test can set
/// the scene it needs.
ResponseBody Function(RequestOptions) _backend({
  int maxAttempts = 7,
  List<Map<String, Object?>> attempts = const [],
}) => (o) {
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
  if (p == '/assessment/quizzes/lesson/l2') {
    return _ok([
      {
        'id': 'q1',
        'title': 'Basics',
        'passingScore': 50,
        'maxAttempts': maxAttempts,
      },
    ]);
  }
  if (p == '/assessment/quizzes/q1/questions') {
    return _ok([
      {
        'id': 'x1',
        'questionText': 'First question?',
        'questionType': 'SINGLE_CHOICE',
        'optionsJson': '["Function","Predicate"]',
      },
      {
        'id': 'x2',
        'questionText': 'Second question?',
        'questionType': 'TRUE_FALSE',
        'optionsJson': '',
      },
    ]);
  }
  if (p == '/assessment/attempts/me') return _ok(attempts);
  if (p == '/assessment/attempts/a1') {
    return _ok({
      'id': 'a1',
      'score': 1,
      'maxScore': 2,
      'status': 'FAILED',
      'questionResults': [
        {
          'questionText': 'First question?',
          'isCorrect': false,
          'options': [
            {'id': 'o1', 'text': 'Function', 'isCorrect': false},
            {'id': 'o2', 'text': 'Predicate', 'isCorrect': true},
          ],
          'selectedOptionId': 'o1',
        },
      ],
    });
  }
  if (p == '/lessons/l2') {
    return _ok({'id': 'l2', 'title': 'Quick check', 'type': 'QUIZ'});
  }
  if (p == '/courses/c1/modules') {
    return _ok([
      {'id': 'm1', 'title': 'Basics'},
    ]);
  }
  if (p == '/modules/m1/lessons') {
    return _ok([
      {'id': 'l2', 'title': 'Quick check', 'type': 'QUIZ'},
    ]);
  }
  if (p == '/learning/progress/me') return _ok([]);
  return ResponseBody.fromString('{}', 404);
};

Future<void> _pump(
  WidgetTester t,
  Widget screen,
  ResponseBody Function(RequestOptions) backend,
) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final tokens = MemoryTokenStore()..write(const Tokens('a', 'r'));
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        tokenStoreProvider.overrideWithValue(tokens),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(
            baseUrl: 'https://x/api/v1',
            tokens: tokens,
            adapter: FakeAdapter(backend),
          ),
        ),
      ],
      child: MaterialApp.router(
        theme: buildTheme(Brightness.light),
        routerConfig: GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => screen)],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('questions are shown one at a time', (t) async {
    final handle = t.ensureSemantics();
    await _pump(
      t,
      const QuizScreen(lessonId: 'l2', courseId: 'c1'),
      (o) => o.path == '/enrollments/courses/c1'
          ? _ok({'id': 'e1', 'courseId': 'c1', 'status': 'ACTIVE'})
          : o.path == '/assessment/quizzes/q1/attempts'
          ? _ok({'id': 'at1'})
          : _backend()(o),
    );
    await t.tap(find.text('Start quiz'));
    await t.pumpAndSettle();

    expect(find.text('Question 1 of 2'), findsOneWidget);
    expect(find.text('First question?'), findsOneWidget);
    expect(find.text('Second question?'), findsNothing);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
    expect(find.text('Previous'), findsNothing);

    await t.tap(find.text('Predicate'));
    await t.pump();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();

    expect(find.text('Question 2 of 2'), findsOneWidget);
    expect(find.text('Second question?'), findsOneWidget);
    expect(find.text('First question?'), findsNothing);
    expect(find.textContaining('Submit'), findsOneWidget);

    // Going back keeps the answer.
    await t.tap(find.text('Previous'));
    await t.pumpAndSettle();
    expect(find.text('First question?'), findsOneWidget);
    handle.dispose();
    await _end(t);
  });

  testWidgets('previous attempts are listed and can be reviewed', (t) async {
    final handle = t.ensureSemantics();
    await _pump(
      t,
      const QuizScreen(lessonId: 'l2', courseId: 'c1'),
      _backend(
        maxAttempts: 3,
        attempts: [
          {
            'id': 'a1',
            'score': 1,
            'maxScore': 2,
            'status': 'FAILED',
            'submittedAt': '2026-12-01T10:00:00',
          },
          {
            'id': 'a2',
            'score': 2,
            'maxScore': 2,
            'status': 'PASSED',
            'submittedAt': '2026-12-02T10:00:00',
          },
          {'id': 'a3', 'score': 0, 'maxScore': 2, 'status': 'IN_PROGRESS'},
        ],
      ),
    );
    expect(find.text('Attempts used: 3 of 3'), findsOneWidget);
    // All three are used up (in-progress ones count), so no new attempt.
    expect(find.text('No attempts left'), findsOneWidget);
    expect(find.text('Your attempts'), findsOneWidget);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
    expect(find.text('100% · Passed'), findsOneWidget);
    expect(find.text('50% · Not passed'), findsOneWidget);
    // The unsubmitted attempt is not listed as a result.
    expect(find.text('0% · Not passed'), findsNothing);

    await t.tap(find.text('50% · Not passed'));
    await t.pumpAndSettle();
    expect(find.text('First question?'), findsOneWidget);
    expect(find.text('Your answer: Function'), findsOneWidget);
    expect(find.text('Correct answer: Predicate'), findsOneWidget);
    expect(find.text('Back to attempts'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);

    await t.tap(find.text('Back to attempts'));
    await t.pumpAndSettle();
    expect(find.text('Your attempts'), findsOneWidget);
    handle.dispose();
    await _end(t);
  });

  testWidgets('a quiz lesson has no skip button until it is completed', (
    t,
  ) async {
    await _pump(t, const LessonScreen('l2', courseId: 'c1'), _backend());
    expect(find.text('Take the quiz'), findsOneWidget);
    expect(find.text('Mark complete & continue'), findsNothing);
    await _end(t);
  });
}
