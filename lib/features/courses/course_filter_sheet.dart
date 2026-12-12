import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import 'course_filter.dart';

/// Bottom sheet to pick price, level and sort order. Returns the new filter,
/// or null when dismissed without pressing Done.
Future<CourseFilter?> showCourseFilterSheet(
  BuildContext context,
  CourseFilter current,
) => showModalBottomSheet<CourseFilter>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _FilterSheet(current),
);

class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.initial);
  final CourseFilter initial;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late CourseFilter _f = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final prices = {
      PriceFilter.all: l.priceAll,
      PriceFilter.free: l.priceFree,
      PriceFilter.paid: l.pricePaid,
    };
    final levels = {
      'BEGINNER': l.levelBeginner,
      'INTERMEDIATE': l.levelIntermediate,
      'ADVANCED': l.levelAdvanced,
    };
    final sorts = {
      CourseSort.newest: l.sortNewest,
      CourseSort.topRated: l.sortTopRated,
      CourseSort.popular: l.sortPopular,
      CourseSort.priceLow: l.sortPriceLow,
      CourseSort.priceHigh: l.sortPriceHigh,
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.filterAndSort, style: text.titleLarge),
            const SizedBox(height: 16),
            Text(l.priceLabel, style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in prices.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _f.price == e.key,
                    onSelected: (_) =>
                        setState(() => _f = _f.copyWith(price: e.key)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l.levelLabel, style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in levels.entries)
                  FilterChip(
                    label: Text(e.value),
                    selected: _f.levels.contains(e.key),
                    onSelected: (on) => setState(() {
                      final next = {..._f.levels};
                      on ? next.add(e.key) : next.remove(e.key);
                      _f = _f.copyWith(levels: next);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l.sortLabel, style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in sorts.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _f.sort == e.key,
                    onSelected: (_) =>
                        setState(() => _f = _f.copyWith(sort: e.key)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _f = const CourseFilter()),
                    child: Text(l.resetFilters),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(_f),
                    child: Text(l.showResults),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
