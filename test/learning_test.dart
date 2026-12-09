import 'dart:convert';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/learning/content_blocks.dart';
import 'package:devflow_academy/features/learning/learning_models.dart';
import 'package:devflow_academy/features/learning/learning_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client_test.dart' show FakeAdapter, json200;

void main() {
  test('lesson blocks are sorted and typed', () {
    final l = LessonDetail.fromJson({
      'id': 'l1',
      'title': 'Intro',
      'type': 'video',
      'contentBlocks': [
        {
          'contentType': 'CODE',
          'contentBody': 'x',
          'codeLanguage': 'java',
          'sortOrder': 2,
        },
        {'contentType': 'TEXT', 'contentBody': '# Hi', 'sortOrder': 1},
        {'contentType': 'WEIRD', 'sortOrder': 3},
      ],
    });
    expect(l.blocks.map((b) => b.type), [
      BlockType.text,
      BlockType.code,
      BlockType.unknown,
    ]);
    expect(l.type, 'VIDEO');
  });

  test('parseCompleted understands the common progress shapes', () {
    expect(
      parseCompleted([
        {'lessonId': 'a', 'status': 'completed'},
        {'lessonId': 'b', 'completed': true},
        {'lessonId': 'c', 'completedAt': '2026-12-01T10:00:00'},
        {'lessonId': 'd', 'status': 'IN_PROGRESS'},
      ]),
      {'a', 'b', 'c'},
    );
  });

  test('outline joins modules, lessons and progress; next/prev work', () async {
    final a = FakeAdapter((o) {
      switch (o.path) {
        case '/courses/c1/modules':
          return json200([
            {'id': 'm1', 'title': 'One'},
            {'id': 'm2', 'title': 'Two'},
          ]);
        case '/modules/m1/lessons':
          return json200([
            {'id': 'l1', 'title': 'A', 'type': 'TEXT'},
            {'id': 'l2', 'title': 'B', 'type': 'QUIZ'},
          ]);
        case '/modules/m2/lessons':
          return json200([
            {'id': 'l3', 'title': 'C', 'type': 'VIDEO'},
          ]);
        case '/learning/progress/me':
          return json200([
            {'lessonId': 'l1', 'status': 'COMPLETED'},
          ]);
      }
      throw StateError('unexpected ${o.path}');
    });
    final repo = LearningRepository(
      ApiClient(baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a),
    );
    final o = await repo.outline('c1');
    expect(o.flat.map((l) => l.id), ['l1', 'l2', 'l3']);
    expect(o.done, 1);
    expect(o.nextUnfinished!.id, 'l2');
    expect(o.neighbour('l2', 1)!.id, 'l3');
    expect(o.neighbour('l1', -1), isNull);
    expect(o.flat[1].isQuiz, isTrue);
  });

  testWidgets('markdown renders, raw HTML is not executed, code is shown', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: const [
              ContentBlockView(
                ContentBlock(
                  BlockType.text,
                  body: '# Heading\n\n<script>alert(1)</script>',
                ),
              ),
              ContentBlockView(
                ContentBlock(
                  BlockType.code,
                  body: 'int x = 1;',
                  language: 'java',
                ),
              ),
              ContentBlockView(
                ContentBlock(BlockType.embedded, body: '<iframe>'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Heading'), findsOneWidget);
    expect(find.textContaining('int x = 1;'), findsOneWidget);
    expect(find.text('java'), findsOneWidget);
  });

  // ---------- contract-exact cases (docs/reference/MOBILE_API_CONTRACT.md) ----------

  test('questions: optionsJson is a JSON string; explanation is ignored', () {
    final q = QuizQuestion.fromJson({
      'id': 'q1',
      'questionText': 'Which interface has test(T t)?',
      'questionType': 'SINGLE_CHOICE',
      'optionsJson':
          '[{"index":0,"text":"Function"},{"index":1,"text":"Predicate"}]',
      'explanation': 'Predicate.test returns boolean.',
      'points': 2,
    });
    expect(q.kind, QuestionKind.single);
    expect(q.options.map((o) => o.index), [0, 1]);
    expect(q.options[1].text, 'Predicate');
    expect(q.points, 2);
    expect(
      QuizQuestion.fromJson({
        'id': 'a',
        'questionType': 'MULTIPLE_CHOICE',
        'optionsJson': '[]',
      }).multi,
      isTrue,
    );
    expect(
      QuizQuestion.fromJson({'id': 'b', 'questionType': 'SHORT_ANSWER'})
          .options,
      isEmpty,
    );
    expect(
      QuizQuestion.fromJson({'id': 'c', 'questionType': 'TRUE_FALSE'})
          .options
          .length,
      2,
    );
    // broken JSON must not crash the screen
    expect(
      QuizQuestion.fromJson({
        'id': 'd',
        'questionType': 'SINGLE_CHOICE',
        'optionsJson': '{oops',
      }).options,
      isEmpty,
    );
  });

  test('quiz info reads pass mark, attempts and time limit', () {
    final q = QuizInfo.fromJson({
      'id': 'z',
      'title': 'T',
      'passingScore': 80,
      'maxAttempts': null,
      'timeLimit': 15,
    });
    expect((q.passingScore, q.maxAttempts, q.timeLimitMinutes), (80, 7, 15));
  });

  test('startAttempt sends the required enrollmentId; no body', () async {
    final a = FakeAdapter((_) => json200({'id': 'att1'}));
    final repo = LearningRepository(
      ApiClient(baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a),
    );
    expect(await repo.startAttempt('quiz1', 'enr1'), 'att1');
    expect(a.requests.single.path, '/assessment/quizzes/quiz1/attempts');
    expect(a.requests.single.queryParameters, {'enrollmentId': 'enr1'});
  });

  test('submit sends numbers, arrays and text keyed by question id', () async {
    Map? body;
    final a = FakeAdapter((o) {
      body = o.data as Map;
      return json200({
        'score': 2,
        'maxScore': 3,
        'status': 'FAILED',
        'passed': null,
        'questionResults': [],
      });
    });
    final repo = LearningRepository(
      ApiClient(baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a),
    );
    final r = await repo.submit('att1', {
      'q1': 1,
      'q2': [0, 2],
      'q3': 'free text',
    });
    expect(
      jsonEncode(body),
      '{"answers":{"q1":1,"q2":[0,2],"q3":"free text"}}',
    );
    expect(r.passed, isFalse); // from status, because `passed` is always null
    expect(r.percentage, 66); // 2*100/3 rounded DOWN, like the server
  });

  test('result: status decides pass; per-question feedback parses', () {
    final r = QuizResult.fromJson({
      'score': 3,
      'maxScore': 3,
      'status': 'PASSED',
      'passed': null,
      'questionResults': [
        {'questionText': 'Q?', 'isCorrect': true, 'explanation': 'because'},
        {'questionText': 'R?', 'isCorrect': null},
      ],
    });
    expect(r.passed, isTrue);
    expect(r.percentage, 100);
    expect(r.questions[0].explanation, 'because');
    expect(r.questions[1].isCorrect, isNull);
    expect(
      const QuizResult(score: 0, maxScore: 0, status: 'FAILED').percentage,
      0,
    );
  });

  test('complete always sends courseId', () async {
    final a = FakeAdapter((_) => json200({'status': 'COMPLETED'}));
    final repo = LearningRepository(
      ApiClient(baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a),
    );
    await repo.complete('les1', 'course1');
    expect(a.requests.single.path, '/learning/progress/lesson/les1/complete');
    expect(a.requests.single.queryParameters, {'courseId': 'course1'});
  });

  test('continue-learning: lastLessonTitle is the NEXT lesson', () {
    final c = ContinueItem.fromJson({
      'enrollmentId': 'e',
      'courseId': 'c1',
      'courseTitle': 'Java',
      'courseThumbnail': null,
      'progressPercentage': 33.3,
      'lastLessonTitle': 'Streams in Java',
      'nextLessonId': 'l9',
    });
    expect(
      (c.nextLessonTitle, c.nextLessonId, c.progress),
      ('Streams in Java', 'l9', 33.3),
    );
  });

  test('lesson duration is `duration`; lesson list has no content', () {
    final l = LessonItem.fromJson({
      'id': 'l',
      'title': 'A',
      'type': 'ARTICLE',
      'duration': 480,
      'freePreview': true,
    });
    expect((l.durationSeconds, l.isFreePreview), (480, true));
  });

  test('VIDEO lesson with only contentUrl still gets a video block', () {
    final l = LessonDetail.fromJson({
      'id': 'l',
      'title': 'V',
      'type': 'VIDEO',
      'contentUrl': 'https://youtu.be/abc',
      'contentBlocks': [],
    });
    expect(l.blocks.single.type, BlockType.video);
    expect(l.blocks.single.mediaUrl, 'https://youtu.be/abc');
    // a video block whose URL is in contentBody
    final b = ContentBlock.fromJson({
      'contentType': 'VIDEO',
      'contentBody': 'https://youtu.be/xyz',
    });
    expect(b.mediaUrl, 'https://youtu.be/xyz');
  });

  test(
    'summary: only PUBLISHED text is present; quiz/code never offer one',
    () {
      LessonDetail l(Map<String, dynamic> j) => LessonDetail.fromJson({
        'id': 'l',
        'title': 't',
        'contentBlocks': [],
        ...j,
      });
      expect(l({}).canRequestSummary, isTrue);
      expect(
        l({'summaryStatus': 'AI_DRAFT'}).canRequestSummary,
        isTrue,
      ); // draft is hidden; request returns it free
      expect(
        l({'summary': 'S', 'summaryStatus': 'PUBLISHED'}).canRequestSummary,
        isFalse,
      );
      expect(l({'type': 'QUIZ'}).canRequestSummary, isFalse);
      expect(l({'type': 'CODE'}).canRequestSummary, isFalse);
    },
  );

  test('summary request returns the text and its draft flag', () async {
    final a = FakeAdapter(
      (_) => json200({'summary': 'Key points', 'status': 'AI_DRAFT'}),
    );
    final repo = LearningRepository(
      ApiClient(baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a),
    );
    final r = await repo.requestSummary('les1');
    expect(a.requests.single.path, '/lessons/les1/summary/request');
    expect((r.summary, r.isDraft), ('Key points', true));
  });
}
