import 'package:flutter/foundation.dart';

class RegistrationController {
  Future<void> Function()? onSubmit;
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(false);
}
