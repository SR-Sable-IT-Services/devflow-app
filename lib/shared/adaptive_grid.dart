import 'package:material_ui/material_ui.dart';

/// How many card columns fit in [width] logical pixels of content.
/// One on phones, two on large phones/small tablets, three on wide tablets.
int columnsFor(double width) => width >= 960 ? 3 : (width >= 600 ? 2 : 1);

/// Lays [items] out in [columns] columns as rows of equal-height cards.
///
/// Rows (not a fixed-height grid) so a card can grow with large text or a
/// long title without overflowing, and neighbours in a row stay the same
/// height. A short last row is padded so its cards keep the column width.
List<Widget> gridRows(List<Widget> items, int columns, {double gap = 10}) {
  if (columns <= 1) {
    return [
      for (final w in items)
        Padding(
          padding: EdgeInsets.only(bottom: gap),
          child: w,
        ),
    ];
  }
  final rows = <Widget>[];
  for (var i = 0; i < items.length; i += columns) {
    final slice = items.sublist(
      i,
      i + columns > items.length ? items.length : i + columns,
    );
    rows.add(
      Padding(
        padding: EdgeInsets.only(bottom: gap),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) SizedBox(width: gap),
                Expanded(
                  child: c < slice.length ? slice[c] : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
  return rows;
}
