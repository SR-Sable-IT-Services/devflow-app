import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_state.dart';
import 'course_models.dart';

/// Courses the learner bookmarked. Stored on this device only (there is no
/// server API for it), so it does not follow them to another phone.
class SavedCourses extends Notifier<List<Course>> {
  static const _key = 'saved_courses_v1';

  @override
  List<Course> build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw == null) return const [];
    try {
      return [
        for (final e in (jsonDecode(raw) as List))
          Course.fromJson((e as Map).cast<String, dynamic>()),
      ];
    } catch (_) {
      return const []; // corrupt data: start empty rather than crash
    }
  }

  bool isSaved(String id) => state.any((c) => c.id == id);

  Future<void> toggle(Course c) async {
    state = isSaved(c.id)
        ? [
            for (final s in state)
              if (s.id != c.id) s,
          ]
        : [c, ...state];
    await ref
        .read(sharedPrefsProvider)
        .setString(_key, jsonEncode([for (final s in state) s.toJson()]));
  }
}

final savedCoursesProvider = NotifierProvider<SavedCourses, List<Course>>(
  SavedCourses.new,
);
