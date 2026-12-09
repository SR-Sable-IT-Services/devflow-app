import 'dart:convert';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/core/theme.dart';
import 'package:devflow_academy/features/certificates/certificates.dart';
import 'package:devflow_academy/features/courses/course_screens.dart';
import 'package:devflow_academy/features/learning/player_screens.dart';
import 'package:devflow_academy/features/learning/quiz_screen.dart';
import 'package:devflow_academy/features/notifications/notifications_screen.dart';
import 'package:devflow_academy/features/profile/profile_screen.dart';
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

Map<String, Object?> _course(int i, {bool free = false}) => {
  'id': 'c$i',
  'title': 'Course $i',
  'slug': 'course-$i',
  'shortDescription': 'Learn things $i',
  'isFree': free,
  'price': free ? 0 : 999,
  'thumbnailUrl': null,
};

Map<String, Object?> _page(List<Object?> items) => {
  'content': items,
  'page': 0,
  'size': items.length,
  'totalElements': items.length,
  'totalPages': 1,
  'first': true,
  'last': true,
};

/// A small signed-in backend with realistic shapes for the learner screens.
ResponseBody _backend(RequestOptions o) {
  final p = o.path;
  if (p == '/users/me') {
    return _ok({
      'id': 'u1',
      'email': 'asha@example.com',
      'firstName': 'Asha',
      'lastName': 'Rao',
      'role': 'USER',
    });
  }
  if (p == '/courses') {
    return _ok(_page([_course(1), _course(2, free: true)]));
  }
  if (p == '/courses/categories') return _ok(['Web', 'Mobile']);
  if (p == '/courses/c1' || p == '/courses/course-1') return _ok(_course(1));
  if (p == '/courses/c1/modules') {
    return _ok([
      {'id': 'm1', 'title': 'Basics'},
    ]);
  }
  if (p == '/modules/m1/lessons') {
    return _ok([
      {'id': 'l1', 'title': 'Intro', 'type': 'TEXT', 'duration': 300},
      {'id': 'l2', 'title': 'Check', 'type': 'QUIZ'},
    ]);
  }
  if (p == '/learning/progress/me') {
    return _ok([
      {'lessonId': 'l1', 'status': 'COMPLETED'},
    ]);
  }
  if (p == '/learning/enrollments') {
    return _ok(
      _page([
        {
          'id': 'e1',
          'courseId': 'c1',
          'courseTitle': 'Course 1',
          'status': 'ACTIVE',
          'progressPercentage': 40,
        },
      ]),
    );
  }
  if (p.startsWith('/enrollments/courses/')) {
    return _ok({'id': 'e1', 'courseId': 'c1', 'status': 'ACTIVE'});
  }
  if (p == '/learning/continue-learning') {
    return _ok([
      {
        'courseId': 'c1',
        'courseTitle': 'Course 1',
        'progressPercentage': 40,
        'nextLessonId': 'l2',
        'lastLessonTitle': 'Check',
      },
    ]);
  }
  if (p == '/lessons/l1') {
    return _ok({
      'id': 'l1',
      'title': 'Intro',
      'type': 'TEXT',
      'contentBlocks': [
        {
          'contentType': 'TEXT',
          'contentBody': '# Hello\nSome text',
          'sortOrder': 1,
        },
        {
          'contentType': 'CODE',
          'contentBody': 'print(1)',
          'codeLanguage': 'python',
          'sortOrder': 2,
        },
        {'contentType': 'EMBEDDED', 'contentBody': '<b>x</b>', 'sortOrder': 3},
      ],
    });
  }
  if (p == '/assessment/quizzes/lesson/l2') {
    return _ok([
      {
        'id': 'q1',
        'title': 'Basics quiz',
        'passingScore': 70,
        'maxAttempts': 7,
      },
    ]);
  }
  if (p == '/assessment/quizzes/q1/questions') return _ok(<Object>[]);
  if (p == '/notifications') {
    return _ok(
      _page([
        {
          'id': 'n1',
          'title': 'Welcome',
          'message': 'Glad you are here',
          'isRead': false,
          'type': 'GENERAL',
          'createdAt': '2026-12-09T10:00:00',
        },
      ]),
    );
  }
  if (p == '/notifications/unread-count') return _ok(1);
  if (p == '/learning/certificates') {
    return _ok([
      {
        'certificateNumber': 'CERT-3F9A1B2C4D5E',
        'courseId': 'c1',
        'courseTitle': 'Course 1',
        'createdAt': '2026-12-09T13:00:00',
      },
    ]);
  }
  return _ok(<Object>[]);
}

void main() {
  final screens = <String, Widget Function()>{
    'home': () => const HomeScreen(),
    'explore': () => const ExploreScreen(),
    'course detail (paid)': () => const CourseDetailScreen('c1'),
    'my learning': () => const MyLearningScreen(),
    'course outline': () => const OutlineScreen('c1'),
    'lesson': () => const LessonScreen('l1', courseId: 'c1'),
    'quiz intro': () =>
        QuizScreen(lessonId: 'l2', courseId: 'c1', onPassed: () {}),
    'notifications': () => const NotificationsScreen(),
    'profile': () => const ProfileScreen(),
    'certificates': () => const CertificatesScreen(),
  };

  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      testWidgets(
        '${e.key} (${dark ? 'dark' : 'light'}) meets a11y guidelines',
        (t) async {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final tokens = MemoryTokenStore()..write(const Tokens('a', 'r'));
          final handle = t.ensureSemantics();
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
                theme: buildTheme(Brightness.light),
                darkTheme: buildTheme(Brightness.dark),
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                routerConfig: GoRouter(
                  routes: [GoRoute(path: '/', builder: (_, _) => e.value())],
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          // Lesson text is deliberately selectable (copy code and notes).
          // Flutter exposes it as read-only text fields that only answer a
          // long press, which the tap-size guideline reports even though they
          // are not buttons. Every other check still runs on that screen.
          if (e.key != 'lesson') {
            await expectLater(t, meetsGuideline(androidTapTargetGuideline));
            await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
          }
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(t, meetsGuideline(textContrastGuideline));
          handle.dispose();
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 1));
        },
      );
    }
  }
}
