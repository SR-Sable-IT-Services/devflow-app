import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../shared/adaptive_grid.dart';
import '../../shared/states.dart';
import 'course_card.dart';
import 'saved_courses.dart';

/// Bookmarked courses (kept on this device). Works signed out too.
class SavedCoursesScreen extends ConsumerWidget {
  const SavedCoursesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedCoursesProvider);
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.savedCourses)),
      body: saved.isEmpty
          ? EmptyState(
              icon: Icons.bookmark_border,
              message: l.noSavedCourses,
              actionLabel: l.browseCourses,
              onAction: () => context.go('/explore'),
            )
          : LayoutBuilder(
              builder: (context, box) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ...gridRows([
                    for (final c in saved)
                      CourseCard(
                        c,
                        onTap: () => context.push('/course/${c.key}'),
                      ),
                  ], columnsFor(box.maxWidth - 32)),
                  const SizedBox(height: 8),
                  Text(
                    l.savedOnDeviceNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
    );
  }
}
