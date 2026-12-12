import 'course_models.dart';

enum PriceFilter { all, free, paid }

enum CourseSort { newest, topRated, popular, priceLow, priceHigh }

/// Filters and sorting for the courses already loaded in Explore. The server
/// only supports search and category (and always sorts newest first), so the
/// rest is applied on the device to the pages that have been fetched.
class CourseFilter {
  const CourseFilter({
    this.price = PriceFilter.all,
    this.levels = const {},
    this.sort = CourseSort.newest,
  });

  final PriceFilter price;

  /// Upper-case difficulty values (BEGINNER, INTERMEDIATE, ADVANCED).
  final Set<String> levels;
  final CourseSort sort;

  bool get isActive =>
      price != PriceFilter.all ||
      levels.isNotEmpty ||
      sort != CourseSort.newest;

  /// How many controls differ from the default (for the button badge).
  int get activeCount =>
      (price != PriceFilter.all ? 1 : 0) +
      (levels.isNotEmpty ? 1 : 0) +
      (sort != CourseSort.newest ? 1 : 0);

  CourseFilter copyWith({
    PriceFilter? price,
    Set<String>? levels,
    CourseSort? sort,
  }) => CourseFilter(
    price: price ?? this.price,
    levels: levels ?? this.levels,
    sort: sort ?? this.sort,
  );

  List<Course> apply(List<Course> input) {
    final out = [
      for (final c in input)
        if (_matches(c)) c,
    ];
    // List.sort is not stable, so break ties by the original (newest) order.
    final order = {for (var i = 0; i < input.length; i++) input[i].id: i};
    int byOrder(Course a, Course b) => order[a.id]!.compareTo(order[b.id]!);
    switch (sort) {
      case CourseSort.newest:
        break;
      case CourseSort.topRated:
        out.sort((a, b) {
          final r = (b.averageRating ?? 0).compareTo(a.averageRating ?? 0);
          return r != 0 ? r : byOrder(a, b);
        });
      case CourseSort.popular:
        out.sort((a, b) {
          final r = b.enrolledCount.compareTo(a.enrolledCount);
          return r != 0 ? r : byOrder(a, b);
        });
      case CourseSort.priceLow:
        out.sort((a, b) {
          final r = (a.free ? 0 : a.effectivePrice).compareTo(
            b.free ? 0 : b.effectivePrice,
          );
          return r != 0 ? r : byOrder(a, b);
        });
      case CourseSort.priceHigh:
        out.sort((a, b) {
          final r = (b.free ? 0 : b.effectivePrice).compareTo(
            a.free ? 0 : a.effectivePrice,
          );
          return r != 0 ? r : byOrder(a, b);
        });
    }
    return out;
  }

  bool _matches(Course c) {
    if (price == PriceFilter.free && !c.free) return false;
    if (price == PriceFilter.paid && c.free) return false;
    if (levels.isNotEmpty &&
        !levels.contains((c.difficultyLevel ?? '').toUpperCase())) {
      return false;
    }
    return true;
  }
}
