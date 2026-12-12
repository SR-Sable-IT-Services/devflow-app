import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_client.dart';

class PageResult<T> {
  const PageResult(this.items, this.last);
  final List<T> items;
  final bool last;
}

/// Parses the backend's `PageResponse` (`content`, `last`, ...) or a bare
/// array (treated as a single, last page).
PageResult<T> parsePage<T>(dynamic data, T Function(Map<String, dynamic>) map) {
  final last = data is Map ? (data['last'] as bool? ?? true) : true;
  return PageResult(asObjectList(data).map(map).toList(), last);
}

class PagedState<T> {
  const PagedState({
    required this.items,
    required this.nextPage,
    required this.last,
    this.loadingMore = false,
    this.moreError,
  });
  final List<T> items;
  final int nextPage;
  final bool last, loadingMore;

  /// Set when loading the NEXT page failed; the pages already shown stay.
  final Object? moreError;

  PagedState<T> copyWith({
    List<T>? items,
    bool? loadingMore,
    Object? moreError,
    bool clearError = false,
  }) => PagedState(
    items: items ?? this.items,
    nextPage: nextPage,
    last: last,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearError ? null : (moreError ?? this.moreError),
  );
}

/// Infinite-scroll list state. Subclass and implement [fetchPage]. The first
/// page is the provider's own loading/error state; later pages never replace
/// the list with an error.
abstract class PagedNotifier<T> extends AsyncNotifier<PagedState<T>> {
  Future<PageResult<T>> fetchPage(int page);

  @override
  Future<PagedState<T>> build() async {
    final r = await fetchPage(0);
    return PagedState(items: r.items, nextPage: 1, last: r.last);
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || s.last || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, clearError: true));
    try {
      final r = await fetchPage(s.nextPage);
      state = AsyncData(
        PagedState(
          items: [...s.items, ...r.items],
          nextPage: s.nextPage + 1,
          last: r.last,
        ),
      );
    } catch (e) {
      state = AsyncData(s.copyWith(loadingMore: false, moreError: e));
    }
  }
}
