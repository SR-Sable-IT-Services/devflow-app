import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../shared/widgets.dart';
import 'course_models.dart';

class CourseCard extends StatelessWidget {
  const CourseCard(this.course, {super.key, required this.onTap});
  final Course course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final l = context.l10n;
    final label = [
      course.title,
      if (course.difficultyLevel != null) course.difficultyLevel!,
      if (course.averageRating != null)
        l.ratedOutOfFive(course.averageRating!.toStringAsFixed(1)),
      course.free ? l.freeLower : '₹${course.effectivePrice}',
    ].join(', ');
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              SizedBox(
                width: 108,
                height: 96,
                child: course.thumbnailUrl == null
                    ? ColoredBox(
                        color: const Color(0x1A6D28D9),
                        child: Icon(
                          Icons.school_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      )
                    : Image.network(
                        course.thumbnailUrl!,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: const Color(0x1A6D28D9),
                          child: Icon(
                            Icons.school_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (course.difficultyLevel != null)
                            course.difficultyLevel!,
                          if (course.averageRating != null)
                            '★ ${course.averageRating!.toStringAsFixed(1)}',
                        ].join(' · '),
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      PriceText(course),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
