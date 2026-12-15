// import 'dart:io';
//
// import 'package:file_picker/file_picker.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
//
// import '../../../../core/providers/branch_sports_provider.dart';
// import '../../../../core/providers/court_import_export_provider.dart';
// import 'controller/add_edit_court_controller.dart';
// import 'widgets/add_edit_court_app_bar.dart';
// import 'widgets/add_edit_court_content.dart';
//
// class AddEditCourtScreen extends ConsumerStatefulWidget {
//   const AddEditCourtScreen({super.key});
//
//   @override
//   ConsumerState<AddEditCourtScreen> createState() =>
//       _AddEditCourtScreenState();
// }
//
// class _AddEditCourtScreenState
//     extends ConsumerState<AddEditCourtScreen>
//     with TickerProviderStateMixin {
//
//   TabController? _branchTabController;
//   TabController? _sportTabController;
//
//   String? _selectedBranch;
//   String? _selectedSport;
//
//   List<String> _branches = [];
//   List<String> _sports = [];
//
//   @override
//   void dispose() {
//     _branchTabController?.dispose();
//     _sportTabController?.dispose();
//     super.dispose();
//   }
//
//   // ----------------------------------------------------------
//   // INIT TAB CONTROLLERS ONLY ONCE
//   // ----------------------------------------------------------
//
//   void _initTabControllers() {
//     if (_branchTabController == null && _branches.isNotEmpty) {
//       _branchTabController = TabController(
//         length: _branches.length,
//         vsync: this,
//       );
//     }
//
//     if (_sportTabController == null && _sports.isNotEmpty) {
//       _sportTabController = TabController(
//         length: _sports.length,
//         vsync: this,
//       );
//     }
//   }
//
//   // ----------------------------------------------------------
//   // INITIAL LOAD (ONLY ONCE)
//   // ----------------------------------------------------------
//
//   @override
//   void initState() {
//     super.initState();
//
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final branchSports = ref.read(branchSportsProvider).value;
//
//       if (branchSports != null && branchSports.data.isNotEmpty) {
//         final branch = branchSports.data.first;
//
//         if (branch.sports.isNotEmpty) {
//           _selectedBranch = branch.branchName;
//           _selectedSport = branch.sports.first.sportName;
//
//           ref.read(addEditCourtControllerProvider.notifier).loadData(
//             branchId: branch.branchId,
//             sportId: branch.sports.first.sportId,
//           );
//         }
//       }
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final branchSportsAsync = ref.watch(branchSportsProvider);
//     final controller =
//     ref.read(addEditCourtControllerProvider.notifier);
//     final state = ref.watch(addEditCourtControllerProvider);
//
//     return Scaffold(
//       backgroundColor: Colors.grey[50],
//       appBar: AddEditCourtAppBar(
//         onSave: _handleSave,
//         onCancel: () => Navigator.pop(context),
//         onExport: _handleExport,
//         onImport: _handleImport,
//       ),
//       body: branchSportsAsync.when(
//         loading: () =>
//         const Center(child: CircularProgressIndicator()),
//         error: (e, _) =>
//             Center(child: Text(e.toString())),
//         data: (branchResponse) {
//
//           /// ================= EMPTY BRANCHES =================
//           if (branchResponse.data.isEmpty) {
//             return const Center(
//               child: Text("No branches available. Please create a branch first."),
//             );
//           }
//
//           /// ================= BRANCHES =================
//           _branches = branchResponse.data.map((b) => b.branchName).toList();
//
//           _selectedBranch ??= _branches.first;
//
//           final selectedBranchObj = branchResponse.data.firstWhere(
//                 (b) => b.branchName == _selectedBranch,
//             orElse: () => branchResponse.data.first,
//           );
//
//           /// ================= SPORTS =================
//           _sports = selectedBranchObj.sports.map((s) => s.sportName).toList();
//
//           if (_sports.isEmpty) {
//             return const Center(
//               child: Text("No sports available for this branch."),
//             );
//           }
//
//           _selectedSport ??= _sports.first;
//
//           /// ================= INIT TAB CONTROLLERS =================
//           _initTabControllers();
//
//           // if (state.isLoading) {
//           //   return const Center(child: CircularProgressIndicator());
//           // }
//
//           return AddEditCourtContent(
//             branches: _branches,
//             sports: _sports,
//             branchTabController: _branchTabController!,
//             sportTabController: _sportTabController!,
//             onBranchTap: (index) {
//               setState(() {
//                 _selectedBranch = _branches[index];
//                 _selectedSport = null;
//               });
//
//               final branch =
//               branchResponse.data[index];
//
//               if (branch.sports.isNotEmpty) {
//                 final firstSport = branch.sports.first;
//
//                 _selectedSport = firstSport.sportName;
//
//                 controller.loadData(
//                   branchId: branch.branchId,
//                   sportId: firstSport.sportId,
//                 );
//               }
//             },
//             onSportTap: (index) {
//               setState(() {
//                 _selectedSport = _sports[index];
//               });
//
//               final sport =
//               selectedBranchObj.sports[index];
//
//               controller.loadData(
//                 branchId: selectedBranchObj.branchId,
//                 sportId: sport.sportId,
//               );
//             },
//
//             // ================= COURTS =================
//             courts: state.courts,
//             onAddCourt: controller.addCourt,
//             onDeleteCourt: controller.deleteCourt,
//             onAddSchedule: controller.addSchedule,
//             onAddPrivilegeSlot:
//             controller.addPrivilegeSlot,
//             onDeleteSchedule:
//             controller.deleteSchedule,
//             onCourtStatusChange:
//                 (court, newStatus) async {
//               controller.updateCourtField(
//                 state.courts.indexOf(court),
//                 "status",
//                 newStatus,
//               );
//               return true;
//             },
//             onUpdateScheduleField:
//             controller.updateScheduleField,
//             onUpdateCourtField:
//             controller.updateCourtField,
//
//             // ================= COACHES =================
//             coaches: state.coaches,
//             isPremiumUser: false,
//             onCheckCoachBookings:
//                 (coach) async => false,
//             onShowCoachBlockingDialog:
//                 (context, coach) async => null,
//             onToggleBlock: (coach) {},
//
//             // ================= BILLING =================
//             billingRates: state.billingRates,
//             onCurrencyChanged: (currency) {},
//             onBillingAmountChanged:
//             controller.updateBillingRate,
//
//             // ================= CHANGE SCHEDULE =================
//             scheduleType: "Closure",
//             fromDate: null,
//             toDate: null,
//             scheduleNote: "",
//             onScheduleTypeChanged: (_) {},
//             onSelectFromDate: () {},
//             onSelectToDate: () {},
//             onScheduleNoteChanged: (_) {},
//             onScheduleCancel: () {},
//             onScheduleSave: () {},
//
//             // ================= GUEST SEATING =================
//             guestSeatingAvailable:
//             state.guestSeatingAvailable,
//             capacity: state.capacity,
//             onGuestSeatingChanged:
//             controller.updateGuestSeating,
//             onCapacityChanged:
//             controller.updateCapacity,
//
//             // ================= SPONSORSHIP =================
//             sponsorships: state.sponsorships,
//             onAddSponsorship:
//             controller.addSponsorship,
//             onDeleteSponsorship:
//             controller.deleteSponsorship,
//             onUpdateSponsorship:
//             controller.updateSponsorship,
//           );
//         },
//       ),
//     );
//   }
//
//   // ----------------------------------------------------------
//   // SAVE
//   // ----------------------------------------------------------
//
//   Future<void> _handleSave() async {
//     final branchId = _getSelectedBranchId();
//     final sportId = _getSelectedSportId();
//
//     try {
//       await ref
//           .read(addEditCourtControllerProvider
//           .notifier)
//           .save(
//         branchId: branchId,
//         sportId: sportId,
//       );
//
//       if (mounted) {
//         _showSuccess("Saved successfully");
//       }
//     } catch (e) {
//       _showError("Error: $e");
//     }
//   }
//
//   // ----------------------------------------------------------
//   // HELPERS
//   // ----------------------------------------------------------
//
//   int _getSelectedBranchId() {
//     final branchSports =
//         ref.read(branchSportsProvider).value;
//
//     if (branchSports == null) return 0;
//
//     if (branchSports.data.isEmpty) return 0;
//
//     final branch =
//     branchSports.data.firstWhere(
//           (b) => b.branchName == _selectedBranch,
//       orElse: () => branchSports.data.first,
//     );
//
//     return branch.branchId;
//   }
//
//   int _getSelectedSportId() {
//     final branchSports =
//         ref.read(branchSportsProvider).value;
//
//     if (branchSports == null || branchSports.data.isEmpty) {
//       return 0;
//     }
//
//     final branch =
//     branchSports.data.firstWhere(
//           (b) => b.branchName == _selectedBranch,
//       orElse: () => branchSports.data.first,
//     );
//
//     if (branch.sports.isEmpty) {
//       return 0;
//     }
//
//     final sport =
//     branch.sports.firstWhere(
//           (s) => s.sportName == _selectedSport,
//       orElse: () => branch.sports.first,
//     );
//
//     return sport.sportId;
//   }
//
//   void _showSuccess(String message) {
//     ScaffoldMessenger.of(context)
//         .showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.green,
//       ),
//     );
//   }
//
//   void _showError(String message) {
//     ScaffoldMessenger.of(context)
//         .showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.red,
//       ),
//     );
//   }
//
//   // ----------------------------------------------------------
//   // EXPORT / IMPORT (unchanged)
//   // ----------------------------------------------------------
//
//   Future<void> _handleExport() async {
//     try {
//       print("Calling export...");
//       final fileUrl =
//       await ref.read(courtExportProvider.future);
//
//       print("Export success: $fileUrl");
//       _showSuccess("Download from: $fileUrl");
//     } catch (e, s) {
//       print("Export error: $e");
//       print(s);
//       _showError(e.toString());
//     }
//   }
//
//   Future<void> _handleImport() async {
//     final result =
//     await FilePicker.platform.pickFiles(
//       type: FileType.custom,
//       allowedExtensions: ['xlsx'],
//     );
//
//     if (result == null ||
//         result.files.single.path == null) return;
//
//     final file =
//     File(result.files.single.path!);
//
//     try {
//       final validationResponse =
//       await ref
//           .read(courtImportValidationProvider(file)
//           .future);
//
//       if (!validationResponse.success) {
//         _showError(validationResponse.message);
//         return;
//       }
//
//       final importResponse =
//       await ref
//           .read(courtImportProvider(file)
//           .future);
//
//       if (importResponse.success) {
//         _showSuccess(
//             "Schedule imported successfully");
//       } else {
//         _showError(importResponse.message);
//       }
//     } catch (e) {
//       _showError(e.toString());
//     }
//   }
// }