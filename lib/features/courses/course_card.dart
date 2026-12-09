import 'package:material_ui/material_ui.dart';

import '../../shared/widgets.dart';
import 'course_models.dart';

class CourseCard extends StatelessWidget {
  const CourseCard(this.course, {super.key, required this.onTap});
  final Course course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(children: [
          SizedBox(
            width: 108,
            height: 96,
            child: course.thumbnailUrl == null
                ? const ColoredBox(color: Color(0x1A6D28D9))
                : Image.network(course.thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: Color(0x1A6D28D9))),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                      [
                        if (course.difficultyLevel != null) course.difficultyLevel!,
                        if (course.averageRating != null)
                          '★ ${course.averageRating!.toStringAsFixed(1)}',
                      ].join(' · '),
                      style: t.bodySmall),
                  const SizedBox(height: 6),
                  PriceText(course),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
