import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/auth/auth_repository.dart';
import 'package:devflow_academy/features/courses/course_repository.dart';
import 'package:devflow_academy/features/learning/learning_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_client_test.dart';

/// A small stateful fake of the backend: sign in, find a free course, enrol,
/// read the outline, complete lessons, pass the quiz. Runs on the repositories
/// the screens use, so the request shapes are checked end to end.
void main() {
  test('learner loop: sign in, enrol, learn, quiz', () async {
    final enrolled = <String>{};
    final done = <String>{};
    final attemptsUsed = <String, int>{};
    var signedIn = false;

    final adapter = FakeAdapter((o) {
      final p = o.path;
      final m = o.method;
      if (p.endsWith('/auth/login') && m == 'POST') {
        expect(o.data, {'email': 'a@b.com', 'password': 'password1'});
        signedIn = true;
        return json200({
          'id': 'u1',
          'email': 'a@b.com',
          'firstName': 'Asha',
          'lastName': 'Rao',
          'role': 'USER',
          'accessToken': 'acc',
          'refreshToken': 'ref',
        });
      }
      if (!signedIn) return status(401);
      expect(o.headers['Authorization'], 'Bearer acc');
      if (p == '/courses/c1') {
        return json200({'id': 'c1', 'title': 'Intro', 'isFree': true});
      }
      if (p == '/enrollments' && m == 'POST') {
        expect(o.queryParameters, {'courseId': 'c1'});
        enrolled.add('c1');
        return json200({});
      }
      if (p == '/enrollments/courses/c1') {
        return enrolled.contains('c1')
            ? json200({
                'id': 'e1',
                'courseId': 'c1',
                'title': 'Intro',
                'progressPercentage': done.length * 50,
                'status': 'ACTIVE',
              })
            : status(404);
      }
      if (p == '/courses/c1/modules') {
        return json200([
          {'id': 'm1', 'title': 'Basics'},
        ]);
      }
      if (p == '/modules/m1/lessons') {
        return json200([
          {'id': 'l1', 'title': 'Read me', 'type': 'ARTICLE', 'duration': 300},
          {'id': 'l2', 'title': 'Check', 'type': 'QUIZ'},
        ]);
      }
      if (p == '/learning/progress/me') {
        return json200([
          for (final id in done) {'lessonId': id, 'status': 'COMPLETED'},
        ]);
      }
      if (p.startsWith('/learning/progress/lesson/') && m == 'POST') {
        if (p.endsWith('/complete')) {
          expect(o.queryParameters['courseId'], 'c1');
          done.add(p.split('/')[4]);
        }
        return json200({});
      }
      if (p == '/assessment/quizzes/lesson/l2') {
        return json200([
          {'id': 'q1', 'title': 'Quiz', 'passingScore': 50},
        ]);
      }
      if (p == '/assessment/quizzes/q1/questions') {
        return json200([
          {
            'id': 'x1',
            'questionText': '1+1?',
            'questionType': 'SINGLE_CHOICE',
            'optionsJson': '["1","2"]',
          },
        ]);
      }
      if (p == '/assessment/quizzes/q1/attempts' && m == 'POST') {
        expect(o.queryParameters, {'enrollmentId': 'e1'});
        attemptsUsed['q1'] = (attemptsUsed['q1'] ?? 0) + 1;
        return json200({'id': 'at1'});
      }
      if (p == '/assessment/attempts/at1/submit' && m == 'POST') {
        expect((o.data as Map)['answers'], {'x1': 1});
        return json200({
          'score': 1,
          'maxScore': 1,
          'status': 'PASSED',
          'questionResults': [
            {'questionText': '1+1?', 'isCorrect': true},
          ],
        });
      }
      return status(404);
    });

    final tokens = MemoryTokenStore();
    final api = ApiClient(
      baseUrl: 'https://x/api/v1',
      tokens: tokens,
      adapter: adapter,
    );
    final auth = AuthRepository(api, tokens);
    final courses = CourseRepository(api);
    final learning = LearningRepository(api);

    final user = await auth.login('a@b.com', 'password1');
    expect(user.firstName, 'Asha');
    expect((await tokens.read())?.access, 'acc');

    expect(
      await courses.enrollment('c1'),
      isNull,
      reason: '404 means not enrolled',
    );
    expect((await courses.get('c1')).isFree, isTrue);
    await courses.enrollFree('c1');
    final enrollment = await courses.enrollment('c1');
    expect(enrollment!.id, 'e1');

    var outline = await learning.outline('c1');
    expect(outline.modules.single.lessons.map((l) => l.id), ['l1', 'l2']);
    expect(outline.completed, isEmpty);

    await learning.start('l1');
    await learning.complete('l1', 'c1');
    outline = await learning.outline('c1');
    expect(outline.completed, {'l1'});

    final quiz = (await learning.quizzesForLesson('l2')).single;
    final qs = await learning.questions(quiz.id);
    expect(qs.single.options.map((o) => o.text), ['1', '2']);
    final attempt = await learning.startAttempt(quiz.id, enrollment.id);
    final result = await learning.submit(attempt, {qs.single.id: 1});
    expect(result.status, 'PASSED');
    expect(result.questions.single.isCorrect, isTrue);
    expect(attemptsUsed['q1'], 1, reason: 'exactly one attempt is spent');

    await learning.complete('l2', 'c1');
    expect((await courses.enrollment('c1'))!.progress, 100);
  });
}
