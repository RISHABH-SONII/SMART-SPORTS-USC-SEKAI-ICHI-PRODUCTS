import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/courts/add_court_schedule/controller/add_court_schedule_controller.dart';
import 'package:smart_sports/courts/controller/add_edit_court_controller.dart';
import 'package:smart_sports/courts/models/branch_sports_response.dart';
import 'package:smart_sports/courts/models/check_court_booking_response.dart';
import 'package:smart_sports/courts/providers/branch_sports_provider.dart';
import 'package:smart_sports/courts/providers/court_import_export_provider.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class AddCourtScheduleActionController {
  AddCourtScheduleActionController(this.ref);

  final WidgetRef ref;

  Future<void> handleSave({
    required BuildContext context,
    required String? selectedBranch,
    required String? selectedSport,
  }) async {
    final branchId = getSelectedBranchId(selectedBranch);
    final sportId = getSelectedSportId(
      selectedBranch: selectedBranch,
      selectedSport: selectedSport,
    );

    if (branchId == 0 || sportId == 0) {
      _showWarning(
        context,
        summary: 'Validation Error',
        message: 'Please select branch and sport',
      );
      return;
    }

    bool _isLoaderVisible = false;
    void _showLoader() {
      if (!_isLoaderVisible && context.mounted) {
        AppLoader.show(context);
        _isLoaderVisible = true;
      }
    }

    void _hideLoader() {
      if (_isLoaderVisible && context.mounted) {
        AppLoader.hide(context);
        _isLoaderVisible = false;
      }
    }

    try {
      _showLoader();
      final scheduleController = ref.read(
        addCourtScheduleControllerProvider.notifier,
      );

      final changedCourts = scheduleController.getChangedExistingCourts();

      if (changedCourts.isNotEmpty) {
        final bookingData = await ref
            .read(addEditCourtControllerProvider.notifier)
            .checkCourtBookingBeforeSave(
              branchId: branchId,
              sportId: sportId,
              changedCourts: changedCourts,
            );

        final hasBooking = bookingData.any(
          (item) =>
              item.updated == true &&
              item.lastBookingDate != null &&
              item.lastBookingDate!.isNotEmpty,
        );

        if (hasBooking) {
          _hideLoader();
          if (!context.mounted) return;

          final confirmed = await _showBookingWarningDialog(
            context: context,
            bookingData: bookingData,
          );

          if (!confirmed) return;
          _showLoader();
        }
      }

      // 1. Save courts
      final saveResponse = await ref
          .read(addEditCourtControllerProvider.notifier)
          .save(branchId: branchId, sportId: sportId);

      if (!context.mounted) return;
      _showSuccess(
        context,
        summary: 'Success',
        message: 'Court schedule has been saved successfully!',
      );

      // 2. Upload pending images (non-blocking — shows its own toast)
      try {
        final courts = ref.read(addCourtScheduleControllerProvider).courts;
        final savedCourts = saveResponse.schedules?.courts ?? [];
        final uploaded = await ref
            .read(addEditCourtControllerProvider.notifier)
            .uploadPendingImages(courts: courts, savedCourts: savedCourts);
        if (uploaded && context.mounted) {
          _showSuccess(
            context,
            summary: 'Success',
            message: 'Image uploaded successfully',
          );
        }
      } catch (_) {
        if (!context.mounted) return;
        _showError(
          context,
          summary: 'Upload Failed',
          message: 'Upload failed. Only JPG, JPEG, PNG allowed.',
        );
      }
    } on ApiException catch (e) {
      _hideLoader();
      if (!context.mounted) return;
      String errorMsg = e.message;
      if (e.errors != null && e.errors!.isNotEmpty) {
        final messages = <String>[];
        e.errors!.forEach((key, value) {
          if (value is List) {
            messages.addAll(value.map((v) => v.toString()));
          } else if (value is String) {
            messages.add(value);
          }
        });
        if (messages.isNotEmpty) {
          errorMsg = messages.join('\n');
        }
      }
      _showError(context, summary: 'Save Failed', message: errorMsg);
    } on Exception catch (e) {
      _hideLoader();
      if (!context.mounted) return;

      final msg = e.toString().replaceFirst('Exception: ', '');
      final isValidation =
          msg.contains('Please add at least one court with valid schedule') ||
          msg.contains('Duplicate court') ||
          msg.contains('seating capacity');

      if (isValidation) {
        _showWarning(context, summary: 'Validation Error', message: msg);
      } else {
        _showError(context, summary: 'Error', message: msg);
      }
    } catch (_) {
      _hideLoader();
      if (!context.mounted) return;
      _showError(context, summary: 'Error', message: 'Something went wrong');
    } finally {
      _hideLoader();
    }
  }

  Future<bool> _showBookingWarningDialog({
    required BuildContext context,
    required List<CheckCourtBookingData> bookingData,
  }) async {
    final affectedBookings = bookingData
        .where(
          (item) =>
              item.updated == true &&
              item.lastBookingDate != null &&
              item.lastBookingDate!.isNotEmpty,
        )
        .toList();

    final message = affectedBookings
        .map((item) {
          return 'Court ID ${item.courtId}: ${item.lastBookingDate}';
        })
        .join('\n');

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          title: const Text('Booking already exists'),
          content: Text(
            'There are already bookings for the updated schedule.\n\n'
            'Last booking date:\n$message\n\n'
            'Do you want to continue updating?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> handleExport(BuildContext context) async {
    AppLoader.show(context);
    try {
      await ref.read(courtExportProvider.future);
      if (!context.mounted) return;
      _showSuccess(
        context,
        summary: 'Success',
        message: 'Export ready for download',
      );
    } catch (e) {
      if (!context.mounted) return;
      _showError(context, summary: 'Error', message: 'Something went wrong');
    } finally {
      if (context.mounted) {
        AppLoader.hide(context);
      }
    }
  }

  Future<void> handleImport(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );

    if (result == null || result.files.single.path == null) return;

    final file = File(result.files.single.path!);

    if (context.mounted) AppLoader.show(context);
    try {
      final validationResponse = await ref.read(
        courtImportValidationProvider(file).future,
      );

      if (!context.mounted) return;

      if (!validationResponse.success) {
        _showError(
          context,
          summary: 'Error',
          message: validationResponse.message,
        );
        return;
      }

      final importResponse = await ref.read(courtImportProvider(file).future);

      if (!context.mounted) return;
      if (importResponse.success) {
        _showSuccess(
          context,
          summary: 'Success',
          message: 'Schedule imported successfully',
        );
      } else {
        _showError(context, summary: 'Error', message: importResponse.message);
      }
    } catch (_) {
      if (!context.mounted) return;
      _showError(context, summary: 'Error', message: 'Something went wrong');
    } finally {
      if (context.mounted) {
        AppLoader.hide(context);
      }
    }
  }

  int getSelectedBranchId(String? selectedBranch) {
    final branchSports = ref.read(branchSportsProvider).value;

    if (branchSports == null || branchSports.data.isEmpty) return 0;
    if (selectedBranch == null || selectedBranch.isEmpty) return 0;

    final branch = branchSports.data.firstWhere(
      (b) => b.branchName == selectedBranch,
      orElse: () => branchSports.data.first,
    );

    return branch.branchId;
  }

  int getSelectedSportId({
    required String? selectedBranch,
    required String? selectedSport,
  }) {
    final branchSports = ref.read(branchSportsProvider).value;

    if (branchSports == null || branchSports.data.isEmpty) return 0;
    if (selectedBranch == null || selectedBranch.isEmpty) return 0;
    if (selectedSport == null || selectedSport.isEmpty) return 0;

    final branch = branchSports.data.firstWhere(
      (b) => b.branchName == selectedBranch,
      orElse: () => branchSports.data.first,
    );

    if (branch.sports.isEmpty) return 0;

    final sport = branch.sports.firstWhere(
      (s) => s.sportName == selectedSport,
      orElse: () => branch.sports.first,
    );

    return sport.sportId;
  }

  List<String> getBranches(BranchSportsResponse response) {
    return response.data.map((e) => e.branchName).toList();
  }

  String getValidSelectedBranch({
    required BranchSportsResponse response,
    required String selectedBranch,
  }) {
    final branches = getBranches(response);

    if (branches.isEmpty) return '';

    if (!branches.contains(selectedBranch)) {
      return branches.first;
    }

    return selectedBranch;
  }

  List<String> getSportsByBranch({
    required BranchSportsResponse response,
    required String selectedBranch,
  }) {
    if (response.data.isEmpty) return [];

    final branch = response.data.firstWhere(
      (b) => b.branchName == selectedBranch,
      orElse: () => response.data.first,
    );

    return branch.sports.map((e) => e.sportName).toList();
  }

  List<Map<String, dynamic>> getCoachesByBranchAndSport({
    required String selectedBranch,
    required String selectedSport,
  }) {
    final response = ref.read(branchSportsProvider).value;
    if (response == null || response.data.isEmpty) return [];

    final branch = response.data.firstWhere(
      (b) => b.branchName == selectedBranch,
      orElse: () => response.data.first,
    );

    if (branch.sports.isEmpty) return [];

    final sport = branch.sports.firstWhere(
      (s) => s.sportName == selectedSport,
      orElse: () => branch.sports.first,
    );

    return sport.coaches.map((coach) {
      return {
        'coach_id': coach.coachId,
        'name': coach.fullName,
        'is_block': coach.isBlock,
        'avatar_url':
            coach.certificateUrl ?? coach.companyLogoUrl ?? coach.companyLogo,
        'specialization': coach.allSports.isNotEmpty
            ? coach.allSports.join(', ')
            : '',
        'experience': coach.expLevelName ?? '',
        'certification': coach.certiFilename ?? '',
        'certification_url':
            (coach.certiFilenameUrl?.isNotEmpty == true
                ? coach.certiFilenameUrl
                : coach.certificateUrl) ??
            '',
        'availability': coach.availability
            .map((a) {
              final day = a.serviceDays.trim();
              final capDay = day.isNotEmpty
                  ? day[0].toUpperCase() + day.substring(1).toLowerCase()
                  : day;
              final start = _to12H(a.serviceStartTime);
              final end = _to12H(a.serviceEndTime);
              if (start.isNotEmpty && end.isNotEmpty) {
                return '$capDay: $start - $end';
              } else if (start.isNotEmpty) {
                return '$capDay: $start';
              }
              return capDay;
            })
            .join('\n'),
      };
    }).toList();
  }

  String getValidSelectedSport({
    required List<String> sports,
    required String selectedSport,
  }) {
    if (sports.isEmpty) return '';

    if (!sports.contains(selectedSport)) {
      return sports.first;
    }

    return selectedSport;
  }

  void _showSuccess(
    BuildContext context, {
    required String summary,
    required String message,
  }) {
    _showToast(
      context,
      summary: summary,
      message: message,
      color: Colors.green,
    );
  }

  void _showWarning(
    BuildContext context, {
    required String summary,
    required String message,
  }) {
    _showToast(
      context,
      summary: summary,
      message: message,
      color: Colors.orange,
    );
  }

  void _showError(
    BuildContext context, {
    required String summary,
    required String message,
  }) {
    _showToast(context, summary: summary, message: message, color: Colors.red);
  }

  void _showToast(
    BuildContext context, {
    required String summary,
    required String message,
    required Color color,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              summary,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 13,
              ),
            ),
            Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  static String _to12H(String t) {
    final clean = t.trim();
    if (clean.isEmpty) return clean;
    if (clean.toUpperCase().contains('AM') || clean.toUpperCase().contains('PM')) {
      return clean;
    }
    final parts = clean.split(':');
    if (parts.isEmpty) return clean;
    final h = int.tryParse(parts[0]);
    if (h == null) return clean;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final period = (h >= 12 && h < 24) ? 'PM' : 'AM';
    final displayH = (h == 0 || h == 24) ? 12 : (h > 12 ? h - 12 : h);
    final mStr = m.toString().padLeft(2, '0');
    return '$displayH:$mStr $period';
  }
}
