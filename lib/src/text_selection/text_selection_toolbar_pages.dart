/// Splits items of [widths] into pages that fit [maxWidth], as iOS's edit
/// menu does: every page but the first has a back chevron and every page
/// but the last a forward one, each [chevronWidth] wide. A page always
/// holds at least one item, even one wider than the space (its label is
/// then cut short). Returns each page's item indices, in order; no items
/// give no pages.
List<List<int>> textSelectionToolbarPages(
  List<double> widths, {
  required double maxWidth,
  required double chevronWidth,
}) {
  final pages = <List<int>>[];
  var i = 0;
  while (i < widths.length) {
    final back = pages.isEmpty ? 0.0 : chevronWidth;
    var rest = 0.0;
    for (var j = i; j < widths.length; j++) {
      rest += widths[j];
    }
    if (rest <= maxWidth - back) {
      pages.add([for (var j = i; j < widths.length; j++) j]);
      break;
    }
    final room = maxWidth - back - chevronWidth;
    final page = <int>[];
    var used = 0.0;
    while (i < widths.length && (page.isEmpty || used + widths[i] <= room)) {
      used += widths[i];
      page.add(i);
      i++;
    }
    pages.add(page);
  }
  return pages;
}
