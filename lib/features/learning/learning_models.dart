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

  factory LessonItem.fromJson(Map<String, dynamic> j) => LessonItem(
        id: j['id'] as String,
        title: _s(j, ['title', 'name']) ?? 'Lesson',
        type: (_s(j, ['type', 'lessonType']) ?? 'TEXT').toUpperCase(),
        durationSeconds: (j['durationSeconds'] as num?)?.toInt(),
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
    return ContentBlock(t,
        body: j['contentBody'] as String?,
        mediaUrl: j['mediaUrl'] as String?,
        language: j['codeLanguage'] as String?);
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
  final String? summary, summaryStatus;

  /// The lesson has no published summary and none is already on its way, so
  /// the learner may ask for one. `summaryStatus` values are not documented:
  /// treat anything that looks pending as "already requested".
  bool get canRequestSummary {
    if (summary != null) return false;
    final st = (summaryStatus ?? '').toUpperCase();
    const pending = ['PENDING', 'REQUESTED', 'GENERATING', 'IN_PROGRESS', 'QUEUED', 'DRAFT'];
    return !pending.contains(st);
  }

  bool get isQuiz => type.toUpperCase() == 'QUIZ';

  factory LessonDetail.fromJson(Map<String, dynamic> j) {
    final blocks = ((j['contentBlocks'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .toList()
      ..sort((a, b) => ((a['sortOrder'] as num?) ?? 0)
          .compareTo((b['sortOrder'] as num?) ?? 0));
    return LessonDetail(
      id: j['id'] as String,
      title: _s(j, ['title', 'name']) ?? 'Lesson',
      type: (_s(j, ['type', 'lessonType']) ?? 'TEXT').toUpperCase(),
      blocks: blocks.map(ContentBlock.fromJson).toList(),
      summary: _s(j, ['summary']),
      summaryStatus: _s(j, ['summaryStatus']),
    );
  }
}

// ---------------- quizzes ----------------

class QuizInfo {
  const QuizInfo(this.id, this.title);
  final String id, title;
  factory QuizInfo.fromJson(Map<String, dynamic> j) =>
      QuizInfo(j['id'] as String, _s(j, ['title', 'name']) ?? 'Quiz');
}

class QuizOption {
  const QuizOption(this.id, this.text);
  final String id, text;
}

class QuizQuestion {
  const QuizQuestion(this.id, this.text, this.options, {this.multi = false});
  final String id, text;
  final List<QuizOption> options;
  final bool multi;

  factory QuizQuestion.fromJson(Map<String, dynamic> j) {
    final type = '${j['questionType'] ?? j['type'] ?? ''}'.toUpperCase();
    final raw = (j['options'] as List?) ?? const [];
    final options = <QuizOption>[
      for (var i = 0; i < raw.length; i++)
        if (raw[i] is Map)
          QuizOption(
              '${(raw[i] as Map)['id'] ?? i}',
              _s((raw[i] as Map).cast<String, dynamic>(),
                      ['optionText', 'text', 'label']) ??
                  '')
        else
          QuizOption('$i', '${raw[i]}'),
    ];
    return QuizQuestion(
      j['id'] as String,
      _s(j, ['questionText', 'text', 'question']) ?? '',
      options,
      multi: type.contains('MULTI') || type.contains('MULTIPLE_ANSWER'),
    );
  }
}

class QuizResult {
  const QuizResult({this.score, this.maxScore, this.percentage, this.passed});
  final num? score, maxScore, percentage;
  final bool? passed;

  factory QuizResult.fromJson(Map<String, dynamic> j) => QuizResult(
        score: j['score'] as num?,
        maxScore: (j['maxScore'] ?? j['totalMarks'] ?? j['totalQuestions']) as num?,
        percentage: (j['percentage'] ?? j['scorePercentage']) as num?,
        passed: j['passed'] as bool? ?? j['isPassed'] as bool?,
      );

  String get headline {
    if (percentage != null) return '${percentage!.round()}%';
    if (score != null && maxScore != null) return '$score / $maxScore';
    if (score != null) return '$score';
    return 'Submitted';
  }
}
