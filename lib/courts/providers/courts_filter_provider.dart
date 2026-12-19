// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../models/courts_filter.dart';
// import 'package:flutter_riverpod/legacy.dart';
// final courtsFilterProvider =
// StateProvider<CourtsFilter>((ref) {
//   return const CourtsFilter(); // default empty filter
// });

import 'package:flutter_riverpod/legacy.dart';

import '../models/courts_filter.dart';

final courtsFilterProvider = StateProvider<CourtsFilter>((ref) {
  return const CourtsFilter(); // default empty filter
});
