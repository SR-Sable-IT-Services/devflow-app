import 'package:material_ui/material_ui.dart';

import '../core/paging.dart';
import 'adaptive_grid.dart';
import 'states.dart';

/// Pull-to-refresh list that loads the next page near the bottom and shows a
/// footer for loading or a failed next page. Header widgets go in [header].
class PagedListView<T> extends StatelessWidget {
  const PagedListView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    required this.itemBuilder,
    this.header = const [],
    this.empty,
    this.padding = const EdgeInsets.all(16),
    this.separator = 10,
    this.adaptive = false,
  });

  final PagedState<T> state;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Widget Function(BuildContext, T) itemBuilder;
  final List<Widget> header;
  final Widget? empty;
  final EdgeInsets padding;
  final double separator;

  /// Lay items out in several columns on wide screens (cards, not rows of text).
  final bool adaptive;

  @override
  Widget build(BuildContext context) {
    if (state.items.isEmpty && empty != null) {
      // Still scrollable so pull-to-refresh works on an empty list.
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: LayoutBuilder(
          builder: (_, c) => ListView(
            children: [
              ...header,
              SizedBox(height: c.maxHeight * 0.6, child: empty),
            ],
          ),
        ),
      );
    }
    final footer = (!state.last || state.moreError != null) ? 1 : 0;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, box) {
          final columns = adaptive
              ? columnsFor(box.maxWidth - padding.horizontal)
              : 1;
          // One list row per grid row (a single item per row on phones).
          final rows = gridRows(
            [for (final item in state.items) itemBuilder(context, item)],
            columns,
            gap: separator,
          );
          return ListView.builder(
            padding: padding,
            itemCount: header.length + rows.length + footer,
            itemBuilder: (context, i) {
              if (i < header.length) return header[i];
              final idx = i - header.length;
              if (idx < rows.length) return rows[idx];
              // footer
              if (state.moreError != null) {
                return Padding(
                  padding: const EdgeInsets.all(8),
                  child: ErrorState(state.moreError!, onRetry: onLoadMore),
                );
              }
              // Asking for the next page from build is the standard infinite-scroll
              // trigger; the notifier ignores repeats while one is in flight.
              WidgetsBinding.instance.addPostFrameCallback((_) => onLoadMore());
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
