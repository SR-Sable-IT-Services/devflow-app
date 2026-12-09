import 'dart:convert';

import '../../l10n/l10n.dart';

// Parsing is deliberately tolerant: the backend DTOs were not available when
// this was written, so each field accepts the likely spellings. If a real
// response differs, fix it here and nowhere else.

String? _s(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    final v = j[k];
    if (v is String && v.isNotEmpty) return v;
  }
  return null;
}

class LessonItem {
  const LessonItem({
    required this.id,
    required this.title,
    required this.type,
    this.durationSeconds,
    this.isFreePreview = false,
  });
  final String id, title, type;
  final int? durationSeconds;
  final bool isFreePreview;

  bool get isQuiz => type.toUpperCase() == 'QUIZ';

  /// "8 min" (rounded up) or null when the length is unknown.
  String? durationLabelFor(AppL10n l) {
    final d = durationSeconds;
    if (d == null || d <= 0) return null;
    return l.minutesShort((d / 60).ceil());
  }

  String typeLabelFor(AppL10n l) => switch (type) {
    'VIDEO' => l.lessonTypeVideo,
    'QUIZ' => l.lessonTypeQuiz,
    'CODE' => l.lessonTypeCode,
    'FILE' => l.lessonTypeDocument,
    _ => l.lessonTypeReading,
  };

  /// English forms for code without a [BuildContext].
  String? get durationLabel => durationLabelFor(englishL10n);
  String get typeLabel => typeLabelFor(englishL10n);

  factory LessonItem.fromJson(Map<String, dynamic> j) => LessonItem(
    id: j['id'] as String,
    title: _s(j, ['title', 'name']) ?? 'Lesson',
    type: (_s(j, ['type', 'lessonType']) ?? 'TEXT').toUpperCase(),
    durationSeconds: (j['duration'] as num?)?.toInt(),
    isFreePreview: j['isFreePreview'] == true || j['freePreview'] == true,
  );
}

class OutlineModule {
  const OutlineModule(this.id, this.title, this.lessons);
  final String id, title;
  final List<LessonItem> lessons;
}

class CourseOutline {
  const CourseOutline(this.modules, this.completed);
  final List<OutlineModule> modules;
  final Set<String> completed;

  List<LessonItem> get flat => [for (final m in modules) ...m.lessons];

  int get done => flat.where((l) => completed.contains(l.id)).length;
  double get fraction => flat.isEmpty ? 0 : done / flat.length;

  LessonItem? get nextUnfinished {
    for (final l in flat) {
      if (!completed.contains(l.id)) return l;
    }
    return null;
  }

  LessonItem? neighbour(String lessonId, int step) {
    final f = flat;
    final i = f.indexWhere((l) => l.id == lessonId);
    final j = i + step;
    return (i < 0 || j < 0 || j >= f.length) ? null : f[j];
  }
}

/// Completed lesson ids from `GET /learning/progress/me`
/// (a list of per-lesson progress rows).
Set<String> parseCompleted(List<Map<String, dynamic>> rows) {
  final out = <String>{};
  for (final r in rows) {
    final id = r['lessonId'] as String?;
    if (id == null) continue;
    final status = '${r['status'] ?? ''}'.toUpperCase();
    if (r['completed'] == true ||
        r['isCompleted'] == true ||
        status == 'COMPLETED' ||
        r['completedAt'] != null) {
      out.add(id);
    }
  }
  return out;
}

enum BlockType { text, video, image, code, file, embedded, unknown }

class ContentBlock {
  const ContentBlock(this.type, {this.body, this.mediaUrl, this.language});
  final BlockType type;
  final String? body, mediaUrl, language;

  factory ContentBlock.fromJson(Map<String, dynamic> j) {
    final t = switch ('${j['contentType']}'.toUpperCase()) {
      'TEXT' => BlockType.text,
      'VIDEO' => BlockType.video,
      'IMAGE' => BlockType.image,
      'CODE' => BlockType.code,
      'FILE' => BlockType.file,
      'EMBEDDED' => BlockType.embedded,
      _ => BlockType.unknown,
    };
    final body = j['contentBody'] as String?;
    var media = j['mediaUrl'] as String?;
    if (t == BlockType.video && (media == null || media.isEmpty)) {
      // "usually a YouTube address in mediaUrl or contentBody"
      media = (body != null && body.trim().startsWith('http'))
          ? body.trim()
          : null;
    }
    return ContentBlock(
      t,
      body: body,
      mediaUrl: media,
      language: j['codeLanguage'] as String?,
    );
  }
}

class LessonDetail {
  const LessonDetail({
    required this.id,
    required this.title,
    required this.type,
    required this.blocks,
    this.summary,
    this.summaryStatus,
  });
  final String id, title, type;
  final List<ContentBlock> blocks;

  /// Non-null only when the summary is PUBLISHED (reviewed). An AI draft is
  /// never included here; `summaryStatus` is then `AI_DRAFT`.
  final String? summary, summaryStatus;

  bool get isQuiz => type.toUpperCase() == 'QUIZ';

  /// Quiz and coding lessons never get a summary (the server answers 400).
  bool get canRequestSummary => summary == null && !isQuiz && type != 'CODE';

  factory LessonDetail.fromJson(Map<String, dynamic> j) {
    final raw =
        ((j['contentBlocks'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .toList()
          ..sort(
            (a, b) => ((a['sortOrder'] as num?) ?? 0).compareTo(
              (b['sortOrder'] as num?) ?? 0,
            ),
          );
    final type = (_s(j, ['type', 'lessonType']) ?? 'TEXT').toUpperCase();
    final blocks = raw.map(ContentBlock.fromJson).toList();

    // VIDEO and FILE lessons may carry their media in `contentUrl` instead of
    // in blocks. It is null unless the caller has access.
    final url = _s(j, ['contentUrl']);
    if (url != null && !blocks.any((b) => b.mediaUrl != null)) {
      if (type == 'VIDEO') {
        blocks.insert(0, ContentBlock(BlockType.video, mediaUrl: url));
      } else if (type == 'FILE') {
        blocks.insert(0, ContentBlock(BlockType.file, mediaUrl: url));
      }
    }
    return LessonDetail(
      id: j['id'] as String,
      title: _s(j, ['title', 'name']) ?? 'Lesson',
      type: type,
      blocks: blocks,
      summary: _s(j, ['summary']),
      summaryStatus: _s(j, ['summaryStatus']),
    );
  }
}

/// Response of `POST /lessons/{id}/summary/request`. Generated on the spot,
/// so there is no "pending" state. A draft is not reviewed: say so.
class SummaryResult {
  const SummaryResult(this.summary, this.status);
  final String summary, status;
  bool get isDraft => status.toUpperCase() == 'AI_DRAFT';
  factory SummaryResult.fromJson(Map<String, dynamic> j) => SummaryResult(
    (j['summary'] as String?) ?? '',
    (j['status'] as String?) ?? 'AI_DRAFT',
  );
}

// ---------------- quizzes ----------------

class QuizInfo {
  const QuizInfo(
    this.id,
    this.title, {
    this.passingScore = 70,
    this.maxAttempts = 7,
    this.timeLimitMinutes,
  });
  final String id, title;

  /// Pass mark in percent.
  final int passingScore;
  final int maxAttempts;

  /// Minutes. NOT enforced by the server; informational only.
  final int? timeLimitMinutes;

  factory QuizInfo.fromJson(Map<String, dynamic> j) => QuizInfo(
    j['id'] as String,
    _s(j, ['title', 'name']) ?? 'Quiz',
    passingScore: (j['passingScore'] as num?)?.toInt() ?? 70,
    maxAttempts: (j['maxAttempts'] as num?)?.toInt() ?? 7,
    timeLimitMinutes: (j['timeLimit'] as num?)?.toInt(),
  );
}

enum QuestionKind { single, multiple, trueFalse, shortAnswer }

class QuizOption {
  const QuizOption(this.index, this.text);

  /// The answer value the server expects (an integer, not the text).
  final int index;
  final String text;
}

class QuizQuestion {
  const QuizQuestion(
    this.id,
    this.text,
    this.kind,
    this.options, {
    this.points = 1,
  });
  final String id, text;
  final QuestionKind kind;
  final List<QuizOption> options;
  final int points;

  bool get multi => kind == QuestionKind.multiple;

  /// Parses `QuizQuestionResponse`. `optionsJson` is a JSON-encoded STRING
  /// holding `[{"index":0,"text":"..."}]`. `explanation` is deliberately
  /// ignored: the server sends it before answering and it may give the answer
  /// away. It is shown from the result instead.
  factory QuizQuestion.fromJson(Map<String, dynamic> j) {
    final kind = switch ('${j['questionType']}'.toUpperCase()) {
      'MULTIPLE_CHOICE' => QuestionKind.multiple,
      'TRUE_FALSE' => QuestionKind.trueFalse,
      'SHORT_ANSWER' => QuestionKind.shortAnswer,
      _ => QuestionKind.single,
    };
    dynamic decoded = j['optionsJson'];
    if (decoded is String && decoded.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(decoded);
      } catch (_) {
        decoded = null;
      }
    }
    final list = decoded is List ? decoded : const [];
    final options = <QuizOption>[
      for (var i = 0; i < list.length; i++)
        if (list[i] is Map)
          QuizOption(
            ((list[i] as Map)['index'] as num?)?.toInt() ?? i,
            '${(list[i] as Map)['text'] ?? ''}',
          )
        else
          QuizOption(i, '${list[i]}'),
    ];
    if (kind == QuestionKind.trueFalse && options.isEmpty) {
      options.addAll(const [QuizOption(0, 'True'), QuizOption(1, 'False')]);
    }
    return QuizQuestion(
      j['id'] as String,
      _s(j, ['questionText']) ?? '',
      kind,
      options,
      points: (j['points'] as num?)?.toInt() ?? 1,
    );
  }
}

class QuestionResult {
  const QuestionResult(
    this.text,
    this.isCorrect,
    this.explanation, {
    this.yourAnswer,
    this.correctAnswers = const [],
  });
  final String text;
  final bool? isCorrect; // null = unanswered
  final String? explanation;

  /// Text of the option the learner picked (single choice only: the server
  /// reports just the first selected option), and the correct option texts.
  final String? yourAnswer;
  final List<String> correctAnswers;

  factory QuestionResult.fromJson(Map<String, dynamic> q) {
    final options = [
      for (final o in ((q['options'] as List?) ?? const []))
        if (o is Map) o,
    ];
    final selectedId = q['selectedOptionId'];
    String? mine;
    for (final o in options) {
      if (selectedId != null && o['id'] == selectedId) mine = '${o['text']}';
    }
    return QuestionResult(
      '${q['questionText'] ?? ''}',
      q['isCorrect'] as bool?,
      q['explanation'] as String?,
      yourAnswer: mine,
      correctAnswers: [
        for (final o in options)
          if (o['isCorrect'] == true) '${o['text']}',
      ],
    );
  }
}

/// One row of `GET /assessment/attempts/me?quizId=` (`QuizAttemptResponse`).
class QuizAttemptSummary {
  const QuizAttemptSummary({
    required this.id,
    required this.score,
    required this.maxScore,
    required this.status,
    this.submittedAt,
  });
  final String id, status;
  final int score, maxScore;
  final DateTime? submittedAt;

  bool get submitted => status.toUpperCase() != 'IN_PROGRESS';
  bool get passed => status.toUpperCase() == 'PASSED';
  int get percentage => maxScore <= 0 ? 0 : (score * 100) ~/ maxScore;

  factory QuizAttemptSummary.fromJson(Map<String, dynamic> j) =>
      QuizAttemptSummary(
        id: j['id'] as String,
        score: (j['score'] as num?)?.toInt() ?? 0,
        maxScore: (j['maxScore'] as num?)?.toInt() ?? 0,
        status: (j['status'] as String?) ?? '',
        submittedAt: DateTime.tryParse('${j['submittedAt'] ?? ''}'),
      );
}

/// `QuizAttemptDetailResponse`. `score` and `maxScore` are POINTS and there is
/// no percentage field; `passed` is always null on the server, so the outcome
/// is read from `status` (PASSED or FAILED).
class QuizResult {
  const QuizResult({
    required this.score,
    required this.maxScore,
    required this.status,
    this.questions = const [],
  });
  final int score, maxScore;
  final String status;
  final List<QuestionResult> questions;

  bool get passed => status.toUpperCase() == 'PASSED';

  /// Same rule as the server: integer division, rounded down.
  int get percentage => maxScore <= 0 ? 0 : (score * 100) ~/ maxScore;

  factory QuizResult.fromJson(Map<String, dynamic> j) => QuizResult(
    score: (j['score'] as num?)?.toInt() ?? 0,
    maxScore: (j['maxScore'] as num?)?.toInt() ?? 0,
    status: (j['status'] as String?) ?? '',
    questions: [
      for (final q in ((j['questionResults'] as List?) ?? const []))
        QuestionResult.fromJson((q as Map).cast<String, dynamic>()),
    ],
  );
}

/// `GET /learning/continue-learning`. Naming trap in the API: `lastLessonTitle`
/// is the title of the NEXT lesson to do, not the last one finished.
class ContinueItem {
  const ContinueItem({
    required this.courseId,
    required this.courseTitle,
    required this.progress,
    this.thumbnail,
    this.nextLessonTitle,
    this.nextLessonId,
  });
  final String courseId, courseTitle;
  final double progress;
  final String? thumbnail, nextLessonTitle, nextLessonId;

  factory ContinueItem.fromJson(Map<String, dynamic> j) => ContinueItem(
    courseId: j['courseId'] as String,
    courseTitle: (j['courseTitle'] as String?) ?? 'Course',
    progress: (j['progressPercentage'] as num?)?.toDouble() ?? 0,
    thumbnail: j['courseThumbnail'] as String?,
    nextLessonTitle: j['lastLessonTitle'] as String?,
    nextLessonId: j['nextLessonId'] as String?,
  );
}
