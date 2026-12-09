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
  summaryTests();
  test('lesson blocks are sorted and typed', () {
    final l = LessonDetail.fromJson({
      'id': 'l1',
      'title': 'Intro',
      'type': 'video',
      'contentBlocks': [
        {'contentType': 'CODE', 'contentBody': 'x', 'codeLanguage': 'java', 'sortOrder': 2},
        {'contentType': 'TEXT', 'contentBody': '# Hi', 'sortOrder': 1},
        {'contentType': 'WEIRD', 'sortOrder': 3},
      ],
    });
    expect(l.blocks.map((b) => b.type),
        [BlockType.text, BlockType.code, BlockType.unknown]);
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
        {'a', 'b', 'c'});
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
            {'id': 'l3', 'title': 'C', 'type': 'VIDEO'}
          ]);
        case '/learning/progress/me':
          return json200([
            {'lessonId': 'l1', 'status': 'COMPLETED'}
          ]);
      }
      throw StateError('unexpected ${o.path}');
    });
    final repo = LearningRepository(ApiClient(
        baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a));
    final o = await repo.outline('c1');
    expect(o.flat.map((l) => l.id), ['l1', 'l2', 'l3']);
    expect(o.done, 1);
    expect(o.nextUnfinished!.id, 'l2');
    expect(o.neighbour('l2', 1)!.id, 'l3');
    expect(o.neighbour('l1', -1), isNull);
    expect(o.flat[1].isQuiz, isTrue);
  });

  test('quiz questions parse option objects and plain strings', () {
    final q = QuizQuestion.fromJson({
      'id': 'q1',
      'questionText': 'Pick',
      'questionType': 'MULTIPLE_ANSWER',
      'options': [
        {'id': 'o1', 'optionText': 'A'},
        {'id': 'o2', 'text': 'B'},
      ],
    });
    expect(q.multi, isTrue);
    expect(q.options.map((o) => o.text), ['A', 'B']);
    final s = QuizQuestion.fromJson({
      'id': 'q2',
      'question': 'T/F',
      'options': ['True', 'False']
    });
    expect(s.options.map((o) => o.id), ['0', '1']);
    expect(s.multi, isFalse);
  });

  test('submit sends answers, then falls back to reading the attempt', () async {
    final seen = <String>[];
    Map? submitted;
    final a = FakeAdapter((o) {
      seen.add('${o.method} ${o.path}');
      if (o.path.endsWith('/submit')) {
        submitted = o.data as Map;
        return json200({'id': 'att1'}); // no score in the submit response
      }
      return json200({'score': 4, 'totalQuestions': 5, 'passed': true});
    });
    final repo = LearningRepository(ApiClient(
        baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a));
    final r = await repo.submit('att1', {'q1': {'o1'}});
    expect(seen, ['POST /assessment/attempts/att1/submit', 'GET /assessment/attempts/att1']);
    expect(jsonEncode(submitted), contains('"questionId":"q1"'));
    expect(r.headline, '4 / 5');
    expect(r.passed, isTrue);
  });

  testWidgets('markdown renders, raw HTML is not executed, code is shown',
      (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: const [
          ContentBlockView(ContentBlock(BlockType.text,
              body: '# Heading\n\n<script>alert(1)</script>')),
          ContentBlockView(ContentBlock(BlockType.code,
              body: 'int x = 1;', language: 'java')),
          ContentBlockView(ContentBlock(BlockType.embedded, body: '<iframe>')),
        ]),
      ),
    ));
    expect(find.text('Heading'), findsOneWidget);
    expect(find.textContaining('int x = 1;'), findsOneWidget);
    expect(find.text('java'), findsOneWidget);
  });
}

void summaryTests() {
  LessonDetail lesson({String? summary, String? status}) => LessonDetail.fromJson({
        'id': 'l',
        'title': 't',
        'summary': ?summary,
        'summaryStatus': ?status,
        'contentBlocks': [],
      });

  group('summary request', () {
    test('offered only when there is no summary and none is pending', () {
      expect(lesson().canRequestSummary, isTrue);
      expect(lesson(status: 'NONE').canRequestSummary, isTrue);
      expect(lesson(summary: 'Short.').canRequestSummary, isFalse);
      expect(lesson(status: 'pending').canRequestSummary, isFalse);
      expect(lesson(status: 'GENERATING').canRequestSummary, isFalse);
    });

    test('posts to the request endpoint', () async {
      final a = FakeAdapter((_) => json200(<String, Object>{}));
      final repo = LearningRepository(ApiClient(
          baseUrl: 'https://x', tokens: MemoryTokenStore(), adapter: a));
      await repo.requestSummary('les1');
      expect(a.requests.single.method, 'POST');
      expect(a.requests.single.path, '/lessons/les1/summary/request');
    });
  });
}
