void main() {
  var d = DateTime(2026, 9, 1);
  print('Weekday: ${d.weekday}');
  var last = DateTime(2026, 10, 0);
  print('Last day: ${last.day}');
  var startOffset = d.weekday % 7;
  print('StartOffset: $startOffset');
  var totalDays = startOffset + last.day;
  print('TotalDays: $totalDays');
  var totalRows = (totalDays / 7).ceil();
  print('TotalRows: $totalRows');
}
