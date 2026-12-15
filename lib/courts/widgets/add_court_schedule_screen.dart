// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
//
// import '../../../../../core/providers/branch_sports_provider.dart';
// import '../controller/add_edit_court_controller.dart';
// import '../controller/controller/add_court_schedule_action_controller.dart';
//
//
// class AddCourtScheduleScreen1 extends ConsumerStatefulWidget {
//   const AddCourtScheduleScreen({super.key});
//
//   @override
//   ConsumerState<AddCourtScheduleScreen> createState() => _AddCourtScheduleScreenState();
// }
//
// class _AddCourtScheduleScreenState extends ConsumerState<AddCourtScheduleScreen> {
//   static const Color pageBg = Color(0xFFF5F7FB);
//   static const Color primaryBlue = Color(0xFF2563EB);
//   static const Color darkText = Color(0xFF111827);
//   static const Color greyText = Color(0xFF64748B);
//   static const Color borderColor = Color(0xFFE5E7EB);
//
//   String selectedBranch = '';
//   String selectedSport = '';
//
//   final List<CourtModel> courts = [];
//   bool isLoadingCourts = false;
//   bool hasLoadedDefaultCourts = false;
//
//   String closureType = 'Closure';
//   String closureFromDateTime = '';
//   String closureToDateTime = '';
//   String closureNote = '';
//
//   /// 🔹 Hardcoded Offers
//   final List<Map<String, dynamic>> hardcodedOffers = [
//     {
//       "type": "Sport Kit",
//       "applicable_to_role": ["Member", "Coach"],
//       "inclusions": "Premium sports kit including jersey & accessories",
//       "currency": "USD",
//       "per_booking_amt": 1000,
//       "per_day_amt": 500,
//       "per_week_amt": 100,
//       "per_month_amt": 800,
//       "per_year_amt": 2000,
//     },
//     {
//       "type": "Training Pack",
//       "applicable_to_role": ["Member"],
//       "inclusions": "Special training access with equipment",
//       "currency": "USD",
//       "per_booking_amt": 800,
//       "per_day_amt": 400,
//       "per_week_amt": 90,
//       "per_month_amt": 700,
//       "per_year_amt": 1500,
//     },
//   ];
//
//   /// 🔹 Hardcoded Billing
//   Map<String, dynamic> hardcodedBilling = {
//     "billing_meter": [
//       {"billing_meter": 1, "charges": 60},
//       {"billing_meter": 2, "charges": 75},
//       {"billing_meter": 3, "charges": 100},
//     ],
//     "guest_seating": 1,
//     "capacity": 5,
//   };
//
//   /// 🔹 Hardcoded Coaches
//   final List<Map<String, dynamic>> hardcodedCoaches = [
//     {
//       "coach_id": 1,
//       "is_block": true,
//       "note": "Kindly provide the reason for the block",
//     },
//     {
//       "coach_id": 2,
//       "is_block": false,
//       "note": "",
//     },
//   ];
//
//   Future<void> _loadCourtData(
//       AddCourtScheduleActionController actionController,
//       ) async {
//     final branch = selectedBranch;
//     final sport = selectedSport;
//
//     if (branch.isEmpty || sport.isEmpty) return;
//
//     setState(() {
//       isLoadingCourts = true;
//       courts.clear();
//     });
//
//     try {
//       await actionController
//           .handleLoadSelectedBranchSportData(
//         context: context,
//         selectedBranch: branch,
//         selectedSport: sport,
//         onLoaded: (loadedCourts) {
//           if (!mounted) return;
//
//           if (selectedBranch != branch || selectedSport != sport) return;
//
//           setState(() {
//             courts
//               ..clear()
//               ..addAll(loadedCourts);
//
//             isLoadingCourts = false;
//           });
//         },
//       );
//     } catch (e) {
//       if (!mounted) return;
//
//       setState(() {
//         isLoadingCourts = false;
//         courts.clear();
//       });
//
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Court data loading timeout / error: $e')),
//       );
//     }
//
//     if (mounted && isLoadingCourts) {
//       setState(() {
//         isLoadingCourts = false;
//       });
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final actionController = AddCourtScheduleActionController(ref);
//     final branchSportsAsync = ref.watch(branchSportsProvider);
//     final courtState = ref.watch(addEditCourtControllerProvider);
//     return Scaffold(
//       backgroundColor: pageBg,
//         appBar: AppBar(
//           elevation: 0,
//           centerTitle: false,
//           foregroundColor: Colors.white,
//           title: const Text(
//             'Add Edit Court Schedule',
//             style: TextStyle(
//               fontWeight: FontWeight.w900,
//               color: Colors.white,
//             ),
//           ),
//           flexibleSpace: Container(
//             decoration: const BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [
//                   Color(0xFF1E3A8A),
//                   Color(0xFF2563EB),
//                   Color(0xFF60A5FA),
//                 ],
//               ),
//             ),
//           ),
//         ),
//           body: branchSportsAsync.when(
//               loading: () => const Center(child: CircularProgressIndicator()),
//               error: (e, _) => Center(child: Text(e.toString())),
//               data: (branchResponse) {
//                 final branches = actionController.getBranches(branchResponse);
//
//                 if (selectedBranch.isEmpty) {
//                   selectedBranch = actionController.getValidSelectedBranch(
//                     response: branchResponse,
//                     selectedBranch: selectedBranch,
//                   );
//                 }
//
//                 final sports = actionController.getSportsByBranch(
//                   response: branchResponse,
//                   selectedBranch: selectedBranch,
//                 );
//
//                 if (selectedSport.isEmpty) {
//                   selectedSport = actionController.getValidSelectedSport(
//                     sports: sports,
//                     selectedSport: selectedSport,
//                   );
//                 }
//                 if (!hasLoadedDefaultCourts &&
//                     selectedBranch.isNotEmpty &&
//                     selectedSport.isNotEmpty) {
//                   hasLoadedDefaultCourts = true;
//
//                   WidgetsBinding.instance.addPostFrameCallback((_) {
//                     if (!mounted) return;
//                     _loadCourtData(actionController);
//                   });
//                 }
//                 return Container(
//           decoration: const BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topCenter,
//               end: Alignment.bottomCenter,
//               colors: [
//                 Color(0xFFEFF6FF),
//                 Color(0xFFF8FAFC),
//                 Color(0xFFFFFFFF),
//               ],
//             ),
//           ),
//           child: Column(
//             children: [
//               _topActionBar(actionController),
//               Expanded(
//                 child: SingleChildScrollView(
//                   padding: const EdgeInsets.all(16),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       _proCard(
//                         title: 'Select Branch',
//                         icon: Icons.apartment_rounded,
//                         child: _branchTabs(branches, actionController),
//                       ),
//                       _proCard(
//                         title: 'Select Sport',
//                         icon: Icons.sports_rounded,
//                         child: _sportSelector(sports,actionController),
//                       ),
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//                         decoration: BoxDecoration(
//                           gradient: const LinearGradient(
//                             colors: [
//                               Color(0xFF2563EB),
//                               Color(0xFF60A5FA),
//                             ],
//                           ),
//                           borderRadius: BorderRadius.circular(18),
//                           boxShadow: [
//                             BoxShadow(
//                               color: primaryBlue.withOpacity(0.20),
//                               blurRadius: 16,
//                               offset: const Offset(0, 8),
//                             ),
//                           ],
//                         ),
//                         child: Row(
//                           children: [
//                             const Expanded(
//                               child: Text(
//                                 'Court Schedule',
//                                 overflow: TextOverflow.ellipsis,
//                                 style: TextStyle(
//                                   fontSize: 20,
//                                   fontWeight: FontWeight.w900,
//                                   color: Colors.white,
//                                 ),
//                               ),
//                             ),
//                             const SizedBox(width: 10),
//                             ElevatedButton.icon(
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor: Colors.white,
//                                 foregroundColor: primaryBlue,
//                                 elevation: 0,
//                                 padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//                                 shape: RoundedRectangleBorder(
//                                   borderRadius: BorderRadius.circular(12),
//                                 ),
//                               ),
//                               onPressed: () {
//                                 ref.read(addEditCourtControllerProvider.notifier).addCourt();
//                               },
//                               icon: const Icon(Icons.add, size: 18),
//                               label: const Text('Add Court'),
//                             ),
//                           ],
//                         ),
//                       ),
//                       // _scheduleClosureCard(),
//                       const SizedBox(height: 14),
//                     if (isLoadingCourts)
//                   const Center(child: CircularProgressIndicator())
//                 else if (courts.isEmpty)
//                 _courtCard(0, CourtModel.dummy(1))
//                 else
//                 ...courts.asMap().entries.map(
//                 (entry) => _courtCard(entry.key, entry.value),
//                 ),
//
//                       const SizedBox(height: 20),
//
//                       _offersSection(hardcodedOffers),
//
//                       const SizedBox(height: 20),
//
//                       _billingSection(hardcodedBilling),
//
//                       const SizedBox(height: 20),
//
//                       _coachesSection(hardcodedCoaches),
//                       const SizedBox(height: 80),
//                     ],
//                   ),
//
//
//                 ),
//               ),
//             ],
//           ),
//         );
//               },
//     ));
//   }
//
//   Widget _coachesSection(List<Map<String, dynamic>> coaches) {
//     return _proCard(
//       title: 'Coaches Block',
//       icon: Icons.person_off_rounded,
//       child: Column(
//         children: coaches.map((coach) {
//           return Container(
//             margin: const EdgeInsets.only(bottom: 12),
//             padding: const EdgeInsets.all(12),
//             decoration: _innerBoxDecoration(),
//             child: Column(
//               children: [
//
//                 Row(
//                   children: [
//                     Expanded(
//                       child: Text(
//                         "Coach ID: ${coach['coach_id']}",
//                         style: const TextStyle(fontWeight: FontWeight.w700),
//                       ),
//                     ),
//                     Switch(
//                       value: coach['is_block'],
//                       activeColor: Colors.red,
//                       onChanged: (value) {
//                         setState(() {
//                           coach['is_block'] = value;
//                         });
//                       },
//                     ),
//                   ],
//                 ),
//
//                 const SizedBox(height: 8),
//
//                 TextFormField(
//                   initialValue: coach['note'],
//                   maxLines: 2,
//                   decoration: _inputDecoration('Block Reason'),
//                   onChanged: (v) => coach['note'] = v,
//                 ),
//               ],
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }
//
//   Widget _billingSection(Map<String, dynamic> billing) {
//     final meters = billing['billing_meter'] as List<dynamic>;
//
//     return _proCard(
//       title: 'Billing & Guest Seating',
//       icon: Icons.receipt_long_rounded,
//       child: Column(
//         children: [
//
//           ...meters.map((meter) {
//             return Padding(
//               padding: const EdgeInsets.only(bottom: 10),
//               child: Row(
//                 children: [
//                   Expanded(
//                     child: Text(
//                       "Meter ${meter['billing_meter']}",
//                       style: const TextStyle(fontWeight: FontWeight.w700),
//                     ),
//                   ),
//                   SizedBox(
//                     width: 120,
//                     child: TextFormField(
//                       initialValue: meter['charges'].toString(),
//                       keyboardType: TextInputType.number,
//                       decoration: _inputDecoration('Charges'),
//                       onChanged: (v) =>
//                       meter['charges'] = int.tryParse(v) ?? 0,
//                     ),
//                   ),
//                 ],
//               ),
//             );
//           }),
//
//           const SizedBox(height: 16),
//
//           TextFormField(
//             initialValue: billing['guest_seating'].toString(),
//             keyboardType: TextInputType.number,
//             decoration: _inputDecoration('Guest Seating Available'),
//             onChanged: (v) =>
//             billing['guest_seating'] = int.tryParse(v) ?? 0,
//           ),
//
//           const SizedBox(height: 12),
//
//           TextFormField(
//             initialValue: billing['capacity'].toString(),
//             keyboardType: TextInputType.number,
//             decoration: _inputDecoration('Seating Capacity'),
//             onChanged: (v) =>
//             billing['capacity'] = int.tryParse(v) ?? 0,
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _offersSection(List<Map<String, dynamic>> offers) {
//     return _proCard(
//       title: 'Offers',
//       icon: Icons.local_offer_rounded,
//       usePrimaryGradient: true,
//       child: Column(
//         children: offers.asMap().entries.map((entry) {
//           final index = entry.key;
//           final offer = entry.value;
//
//           final roles =
//           (offer['applicable_to_role'] as List<dynamic>).cast<String>();
//
//           return Container(
//             margin: const EdgeInsets.only(bottom: 16),
//             padding: const EdgeInsets.all(14),
//             decoration: _innerBoxDecoration(),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//
//                 /// Offer Type
//                 TextFormField(
//                   initialValue: offer['type'],
//                   decoration: _inputDecoration('Offer Type'),
//                   onChanged: (v) => offer['type'] = v,
//                 ),
//
//                 const SizedBox(height: 10),
//
//                 /// Roles
//                 Wrap(
//                   spacing: 8,
//                   children: ["Member", "Coach"].map((role) {
//                     final isSelected = roles.contains(role);
//
//                     return FilterChip(
//                       label: Text(role),
//                       selected: isSelected,
//                       selectedColor: primaryBlue.withOpacity(0.2),
//                       onSelected: (selected) {
//                         setState(() {
//                           if (selected) {
//                             roles.add(role);
//                           } else {
//                             roles.remove(role);
//                           }
//                           offer['applicable_to_role'] = roles;
//                         });
//                       },
//                     );
//                   }).toList(),
//                 ),
//
//                 const SizedBox(height: 10),
//
//                 /// Inclusions
//                 TextFormField(
//                   initialValue: offer['inclusions'],
//                   maxLines: 2,
//                   decoration: _inputDecoration('Inclusions'),
//                   onChanged: (v) => offer['inclusions'] = v,
//                 ),
//
//                 const SizedBox(height: 12),
//
//                 /// Pricing
//                 GridView.count(
//                   shrinkWrap: true,
//                   physics: const NeverScrollableScrollPhysics(),
//                   crossAxisCount: 2,
//                   crossAxisSpacing: 10,
//                   mainAxisSpacing: 10,
//                   childAspectRatio: 3,
//                   children: [
//                     _editablePriceField("Per Booking", offer, 'per_booking_amt'),
//                     _editablePriceField("Per Day", offer, 'per_day_amt'),
//                     _editablePriceField("Per Week", offer, 'per_week_amt'),
//                     _editablePriceField("Per Month", offer, 'per_month_amt'),
//                     _editablePriceField("Per Year", offer, 'per_year_amt'),
//                   ],
//                 ),
//               ],
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }
//   Widget _editablePriceField(
//       String label,
//       Map<String, dynamic> offer,
//       String key,
//       ) {
//     return TextFormField(
//       initialValue: offer[key].toString(),
//       keyboardType: TextInputType.number,
//       decoration: _inputDecoration(label),
//       onChanged: (v) => offer[key] = int.tryParse(v) ?? 0,
//     );
//   }
//   Widget _proCard({
//     required String title,
//     required Widget child,
//     Widget? action,
//     IconData icon = Icons.grid_view_rounded,
//     bool usePrimaryGradient = false, // 👈 add this
//   }) {
//     return Container(
//       width: double.infinity,
//       margin: const EdgeInsets.only(bottom: 18),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(22),
//         border: Border.all(color: const Color(0xFFE5E7EB)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.06),
//             blurRadius: 24,
//             offset: const Offset(0, 10),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//             decoration: BoxDecoration(
//               gradient: usePrimaryGradient
//                   ? const LinearGradient(
//                 colors: [
//                   Color(0xFF2563EB),
//                   Color(0xFF60A5FA),
//                 ],
//               )
//                   : const LinearGradient(
//                 colors: [
//                   Color(0xFFF8FAFC),
//                   Color(0xFFEFF6FF),
//                 ],
//               ),
//               borderRadius: const BorderRadius.vertical(
//                 top: Radius.circular(22),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   height: 34,
//                   width: 34,
//                   decoration: BoxDecoration(
//                     color: usePrimaryGradient
//                         ? Colors.white.withOpacity(0.2)
//                         : primaryBlue.withOpacity(0.12),
//                     borderRadius: BorderRadius.circular(10),
//                   ),
//                   child: Icon(
//                     icon,
//                     size: 18,
//                     color: usePrimaryGradient ? Colors.white : primaryBlue,
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text(
//                     title,
//                     overflow: TextOverflow.ellipsis,
//                     style: TextStyle(
//                       fontSize: 17,
//                       fontWeight: FontWeight.w900,
//                       color: usePrimaryGradient
//                           ? Colors.white
//                           : darkText,
//                     ),
//                   ),
//                 ),
//                 if (action != null) action,
//               ],
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(16),
//             child: child,
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _branchTabs(List<String> branches,AddCourtScheduleActionController actionController,) {
//     return SizedBox(
//       height: 48,
//       child: Row(
//         children: branches.map((branch) {
//           final selected = selectedBranch == branch;
//
//           return Expanded(
//             child: GestureDetector(
//               onTap: () {
//                 final branchSportsValue = ref.read(branchSportsProvider).value;
//                 if (branchSportsValue == null) return;
//
//                 final sports = actionController.getSportsByBranch(
//                   response: branchSportsValue,
//                   selectedBranch: branch,
//                 );
//
//                 final firstSport = sports.isNotEmpty ? sports.first : '';
//
//                 setState(() {
//                   selectedBranch = branch;
//                   selectedSport = firstSport;
//                   hasLoadedDefaultCourts = true;
//                   courts.clear();
//                 });
//
//                 _loadCourtData(actionController);
//               },
//               child: AnimatedContainer(
//                 duration: const Duration(milliseconds: 200),
//                 margin: const EdgeInsets.only(right: 8),
//                 alignment: Alignment.center,
//                 decoration: BoxDecoration(
//                   color: selected ? primaryBlue : const Color(0xFFF1F5F9),
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(
//                     color: selected ? primaryBlue : const Color(0xFFE2E8F0),
//                   ),
//                 ),
//                 child: Text(
//                   branch,
//                   style: TextStyle(
//                     color: selected ? Colors.white : greyText,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),
//               ),
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }
//
//   Widget _sportSelector(List<String> sports,AddCourtScheduleActionController actionController) {
//     return SizedBox(
//       height: 100,
//       child: ListView.separated(
//         scrollDirection: Axis.horizontal,
//         itemCount: sports.length,
//         separatorBuilder: (_, __) => const SizedBox(width: 12),
//         itemBuilder: (context, index) {
//           final sport = sports[index];
//           final isSelected = selectedSport == sport;
//
//           return GestureDetector(
//             onTap: () {
//               setState(() {
//                 selectedSport = sport;
//                 hasLoadedDefaultCourts = true;
//                 courts.clear();
//               });
//
//               _loadCourtData(actionController);
//             },
//             child: AnimatedContainer(
//               duration: const Duration(milliseconds: 220),
//               width: 104,
//               clipBehavior: Clip.antiAlias,
//               decoration: BoxDecoration(
//                 color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
//                 borderRadius: BorderRadius.circular(18),
//                 border: Border.all(
//                   color: isSelected ? primaryBlue : borderColor,
//                 ),
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.04),
//                     blurRadius: 14,
//                     offset: const Offset(0, 6),
//                   ),
//                 ],
//               ),
//               child: Column(
//                 children: [
//                   Expanded(
//                     child: Padding(
//                       padding: const EdgeInsets.all(12),
//                       child: Column(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           _sportIcon(sport),
//                           const SizedBox(height: 8),
//                           Text(
//                             sport,
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                             style: TextStyle(
//                               fontSize: 13,
//                               fontWeight: FontWeight.w800,
//                               color: isSelected ? primaryBlue : darkText,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 220),
//                     height: 3,
//                     width: double.infinity,
//                     color: isSelected ? primaryBlue : Colors.transparent,
//                   ),
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
//
//   Widget _courtCard(int courtIndex, CourtModel court) {
//     return _proCard(
//       title: 'Court ${courtIndex + 1}',
//       icon: Icons.stadium_rounded,
//       action: courts.length > 1
//           ? IconButton(
//         onPressed: () {
//           setState(() {
//             courts.removeAt(courtIndex);
//           });
//         },
//         icon: const Icon(Icons.delete_outline, color: Colors.red),
//       )
//           : null,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           TextFormField(
//             initialValue: court.courtNumber,
//             keyboardType: TextInputType.number,
//             decoration: _inputDecoration('Court Number'),
//             onChanged: (v) => court.courtNumber = v,
//           ),
//           const SizedBox(height: 12),
//           _courtTypeSwitch(court),
//           const SizedBox(height: 12),
//           TextFormField(
//             initialValue: court.discount,
//             keyboardType: TextInputType.number,
//             decoration: _inputDecoration('Discount %'),
//             onChanged: (v) => court.discount = v,
//           ),
//           const SizedBox(height: 20),
//           _subHeader(
//             title: 'Full Day Service Time',
//             icon: Icons.access_time_rounded,
//           ),
//           _checkboxTile(
//             value: court.repeatSchedule,
//             title: 'Repeat Same Schedule For All Other Courts',
//             onChanged: (v) {
//               setState(() {
//                 court.repeatSchedule = v ?? false;
//               });
//             },
//           ),
//           Align(
//             alignment: Alignment.centerRight,
//             child: TextButton.icon(
//               onPressed: () {
//                 setState(() {
//                   court.schedules.add(ScheduleModel.dummy());
//                 });
//               },
//               icon: const Icon(Icons.add),
//               label: const Text('Add Schedule'),
//             ),
//           ),
//           ...court.schedules.asMap().entries.map(
//                 (entry) => _scheduleCard(court, entry.key, entry.value),
//           ),
//           const SizedBox(height: 18),
//           _subHeader(
//             title: 'Privilege Slots',
//             icon: Icons.workspace_premium_outlined,
//           ),
//           _checkboxTile(
//             value: court.repeatSlot,
//             title: 'Repeat Same Slot For All Other Courts',
//             onChanged: (v) {
//               setState(() {
//                 court.repeatSlot = v ?? false;
//               });
//             },
//           ),
//           Align(
//             alignment: Alignment.centerRight,
//             child: TextButton.icon(
//               onPressed: () {
//                 setState(() {
//                   court.slots.add(PrivilegeSlotModel.dummy());
//                 });
//               },
//               icon: const Icon(Icons.add),
//               label: const Text('Add Slot'),
//             ),
//           ),
//           ...court.slots.asMap().entries.map(
//                 (entry) => _slotCard(court, entry.key, entry.value),
//           ),
//           const SizedBox(height: 12),
//           _checkboxTile(
//             value: court.breakAfterBooking,
//             title: 'Break After Each Booking',
//             onChanged: (v) {
//               setState(() {
//                 court.breakAfterBooking = v ?? false;
//               });
//             },
//           ),
//           if (court.breakAfterBooking) ...[
//             const SizedBox(height: 8),
//             TextFormField(
//               initialValue: court.breakMinutes,
//               keyboardType: TextInputType.number,
//               decoration: _inputDecoration('Break Time In Minutes'),
//               onChanged: (v) => court.breakMinutes = v,
//             ),
//           ],
//           const SizedBox(height: 12),
//           Row(
//             children: [
//               Expanded(
//                 child: TextFormField(
//                   initialValue: court.maxPlayers,
//                   keyboardType: TextInputType.number,
//                   decoration: _inputDecoration('Max Players'),
//                   onChanged: (v) => court.maxPlayers = v,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: TextFormField(
//                   initialValue: court.maxTeams,
//                   keyboardType: TextInputType.number,
//                   decoration: _inputDecoration('Max Teams'),
//                   onChanged: (v) => court.maxTeams = v,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),
//           _statusSelector(court),
//         ],
//       ),
//     );
//   }
//
//   Widget _courtTypeSwitch(CourtModel court) {
//     return Container(
//       padding: const EdgeInsets.all(4),
//       decoration: BoxDecoration(
//         color: const Color(0xFFF1F5F9),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: const Color(0xFFE2E8F0)),
//       ),
//       child: Row(
//         children: [
//           _typeOption(
//             title: 'Indoor',
//             icon: Icons.home_work_outlined,
//             selected: court.type == 'Indoor',
//             onTap: () {
//               setState(() {
//                 court.type = 'Indoor';
//               });
//             },
//           ),
//           _typeOption(
//             title: 'Outdoor',
//             icon: Icons.wb_sunny_outlined,
//             selected: court.type == 'Outdoor',
//             onTap: () {
//               setState(() {
//                 court.type = 'Outdoor';
//               });
//             },
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _typeOption({
//     required String title,
//     required IconData icon,
//     required bool selected,
//     required VoidCallback onTap,
//   }) {
//     return Expanded(
//       child: GestureDetector(
//         onTap: onTap,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 200),
//           padding: const EdgeInsets.symmetric(vertical: 12),
//           decoration: BoxDecoration(
//             color: selected ? Colors.white : Colors.transparent,
//             borderRadius: BorderRadius.circular(13),
//             boxShadow: selected
//                 ? [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.06),
//                 blurRadius: 10,
//                 offset: const Offset(0, 4),
//               ),
//             ]
//                 : [],
//           ),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(
//                 icon,
//                 size: 18,
//                 color: selected ? primaryBlue : greyText,
//               ),
//               const SizedBox(width: 6),
//               Text(
//                 title,
//                 style: TextStyle(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w800,
//                   color: selected ? primaryBlue : greyText,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _scheduleCard(
//       CourtModel court,
//       int index,
//       ScheduleModel schedule,
//       ) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 14),
//       padding: const EdgeInsets.all(14),
//       decoration: _innerBoxDecoration(),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               const Icon(Icons.calendar_month, size: 18, color: primaryBlue),
//               const SizedBox(width: 8),
//               Text(
//                 'Schedule ${index + 1}',
//                 style: const TextStyle(
//                   fontWeight: FontWeight.w800,
//                   color: darkText,
//                 ),
//               ),
//               const Spacer(),
//               if (court.schedules.length > 1)
//                 IconButton(
//                   onPressed: () {
//                     setState(() {
//                       court.schedules.removeAt(index);
//                     });
//                   },
//                   icon: const Icon(Icons.delete_outline, color: Colors.red),
//                 ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Row(
//             children: [
//               Expanded(
//                 child: TextFormField(
//                   readOnly: true,
//                   controller: TextEditingController(text: schedule.startDate),
//                   decoration: _inputDecoration('Start Date').copyWith(
//                     suffixIcon: const Icon(Icons.calendar_month),
//                   ),
//                   onTap: () {
//                     _pickDate(
//                       currentValue: schedule.startDate,
//                       onSelected: (value) {
//                         setState(() {
//                           schedule.startDate = value;
//                         });
//                       },
//                     );
//                   },
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: TextFormField(
//                   readOnly: true,
//                   controller: TextEditingController(text: schedule.endDate),
//                   decoration: _inputDecoration('End Date').copyWith(
//                     suffixIcon: const Icon(Icons.calendar_month),
//                   ),
//                   onTap: () {
//                     _pickDate(
//                       currentValue: schedule.endDate,
//                       onSelected: (value) {
//                         setState(() {
//                           schedule.endDate = value;
//                         });
//                       },
//                     );
//                   },
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 14),
//           ...schedule.days.asMap().entries.map(
//                 (entry) => _dayTimeRow(schedule, entry.key, entry.value),
//           ),
//           Align(
//             alignment: Alignment.centerRight,
//             child: TextButton.icon(
//               onPressed: () {
//                 setState(() {
//                   schedule.days.add(
//                     DayTimeModel('Sunday', '09:00', '18:00'),
//                   );
//                 });
//               },
//               icon: const Icon(Icons.add),
//               label: const Text('Add Day'),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _dayTimeRow(
//       ScheduleModel schedule,
//       int index,
//       DayTimeModel day,
//       ) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 10),
//       padding: const EdgeInsets.all(10),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: borderColor),
//       ),
//       child: Column(
//         children: [
//           DropdownButtonFormField<String>(
//             value: day.day,
//             decoration: _inputDecoration('Week Day'),
//             items: [
//               'Monday',
//               'Tuesday',
//               'Wednesday',
//               'Thursday',
//               'Friday',
//               'Saturday',
//               'Sunday',
//             ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
//             onChanged: (v) {
//               setState(() {
//                 day.day = v!;
//               });
//             },
//           ),
//           const SizedBox(height: 10),
//           Row(
//             children: [
//               Expanded(
//                 child: TextFormField(
//                   readOnly: true,
//                   controller: TextEditingController(text: day.startTime),
//                   decoration: _inputDecoration('Start Time').copyWith(
//                     suffixIcon: const Icon(Icons.access_time),
//                   ),
//                   onTap: () {
//                     _pickTime(
//                       currentValue: day.startTime,
//                       onSelected: (value) {
//                         setState(() {
//                           day.startTime = value;
//                         });
//                       },
//                     );
//                   },
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: TextFormField(
//                   readOnly: true,
//                   controller: TextEditingController(text: day.endTime),
//                   decoration: _inputDecoration('End Time').copyWith(
//                     suffixIcon: const Icon(Icons.access_time),
//                   ),
//                   onTap: () {
//                     _pickTime(
//                       currentValue: day.endTime,
//                       onSelected: (value) {
//                         setState(() {
//                           day.endTime = value;
//                         });
//                       },
//                     );
//                   },
//                 ),
//               ),
//               IconButton(
//                 onPressed: () {
//                   setState(() {
//                     schedule.days.removeAt(index);
//                   });
//                 },
//                 icon: const Icon(Icons.close, color: Colors.red),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _slotCard(
//       CourtModel court,
//       int index,
//       PrivilegeSlotModel slot,
//       ) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 10),
//       padding: const EdgeInsets.all(12),
//       decoration: _innerBoxDecoration(),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               const Icon(Icons.timer_outlined, size: 18, color: primaryBlue),
//               const SizedBox(width: 8),
//               Text(
//                 'Slot ${index + 1}',
//                 style: const TextStyle(
//                   fontWeight: FontWeight.w800,
//                   color: darkText,
//                 ),
//               ),
//               const Spacer(),
//               IconButton(
//                 onPressed: () {
//                   setState(() {
//                     court.slots.removeAt(index);
//                   });
//                 },
//                 icon: const Icon(Icons.delete_outline, color: Colors.red),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           TextFormField(
//             initialValue: slot.day,
//             decoration: _inputDecoration('Day'),
//             onChanged: (v) => slot.day = v,
//           ),
//           const SizedBox(height: 10),
//           Row(
//             children: [
//               Expanded(
//                 child: TextFormField(
//                   readOnly: true,
//                   controller: TextEditingController(text: slot.startTime),
//                   decoration: _inputDecoration('Start Time').copyWith(
//                     suffixIcon: const Icon(Icons.access_time),
//                   ),
//                   onTap: () {
//                     _pickTime(
//                       currentValue: slot.startTime,
//                       onSelected: (value) {
//                         setState(() {
//                           slot.startTime = value;
//                         });
//                       },
//                     );
//                   },
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: TextFormField(
//                   readOnly: true,
//                   controller: TextEditingController(text: slot.endTime),
//                   decoration: _inputDecoration('End Time').copyWith(
//                     suffixIcon: const Icon(Icons.access_time),
//                   ),
//                   onTap: () {
//                     _pickTime(
//                       currentValue: slot.endTime,
//                       onSelected: (value) {
//                         setState(() {
//                           slot.endTime = value;
//                         });
//                       },
//                     );
//                   },
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _statusSelector(CourtModel court) {
//     final statuses = ['Available', 'Maintenance', 'Unavailable'];
//
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'Court Status',
//           style: TextStyle(
//             fontWeight: FontWeight.w800,
//             color: darkText,
//           ),
//         ),
//         const SizedBox(height: 10),
//         Wrap(
//           spacing: 10,
//           runSpacing: 10,
//           children: statuses.map((status) {
//             final selected = court.status == status;
//
//             Color color;
//             if (status == 'Available') {
//               color = const Color(0xFF16A34A);
//             } else if (status == 'Maintenance') {
//               color = const Color(0xFFF59E0B);
//             } else {
//               color = const Color(0xFFDC2626);
//             }
//
//             return GestureDetector(
//               onTap: () {
//                 setState(() {
//                   court.status = status;
//                 });
//               },
//               child: AnimatedContainer(
//                 duration: const Duration(milliseconds: 200),
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 14,
//                   vertical: 10,
//                 ),
//                 decoration: BoxDecoration(
//                   color: selected ? color.withOpacity(0.12) : Colors.white,
//                   borderRadius: BorderRadius.circular(30),
//                   border: Border.all(
//                     color: selected ? color : borderColor,
//                   ),
//                 ),
//                 child: Text(
//                   status,
//                   style: TextStyle(
//                     color: selected ? color : greyText,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),
//               ),
//             );
//           }).toList(),
//         ),
//       ],
//     );
//   }
//
//
//   Future<void> _pickDate({
//     required String currentValue,
//     required ValueChanged<String> onSelected,
//   }) async {
//     final initialDate = _parseDate(currentValue) ?? DateTime.now();
//
//     final pickedDate = await showDatePicker(
//       context: context,
//       initialDate: initialDate,
//       firstDate: DateTime(2020),
//       lastDate: DateTime(2100),
//     );
//
//     if (pickedDate == null) return;
//
//     final formattedDate =
//         '${pickedDate.year.toString().padLeft(4, '0')}-'
//         '${pickedDate.month.toString().padLeft(2, '0')}-'
//         '${pickedDate.day.toString().padLeft(2, '0')}';
//
//     onSelected(formattedDate);
//   }
//
//   Future<void> _pickTime({
//     required String currentValue,
//     required ValueChanged<String> onSelected,
//   }) async {
//     final initialTime = _parseTime(currentValue) ?? TimeOfDay.now();
//
//     final pickedTime = await showTimePicker(
//       context: context,
//       initialTime: initialTime,
//     );
//
//     if (pickedTime == null) return;
//
//     final formattedTime =
//         '${pickedTime.hour.toString().padLeft(2, '0')}:'
//         '${pickedTime.minute.toString().padLeft(2, '0')}:00';
//
//     onSelected(formattedTime);
//   }
//
//   DateTime? _parseDate(String value) {
//     if (value.isEmpty) return null;
//
//     try {
//       return DateTime.parse(value);
//     } catch (_) {
//       return null;
//     }
//   }
//
//   TimeOfDay? _parseTime(String value) {
//     if (value.isEmpty) return null;
//
//     final parts = value.split(':');
//     if (parts.length < 2) return null;
//
//     final hour = int.tryParse(parts[0]);
//     final minute = int.tryParse(parts[1]);
//
//     if (hour == null || minute == null) return null;
//
//     return TimeOfDay(hour: hour, minute: minute);
//   }
//   Widget _topActionBar(AddCourtScheduleActionController actionController) {
//     return Container(
//       width: double.infinity,
//       margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
//       padding: const EdgeInsets.all(10),
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.96),
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: borderColor),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 16,
//             offset: const Offset(0, 8),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           _actionButton(
//             title: 'Import',
//             icon: Icons.file_upload_outlined,
//             color: const Color(0xFF7C3AED),
//             message: 'Import clicked',
//             onTap: () => actionController.handleImport(context),
//           ),
//           const SizedBox(width: 8),
//           _actionButton(
//             title: 'Export',
//             icon: Icons.file_download_outlined,
//             color: const Color(0xFF0891B2),
//             message: 'Export clicked',
//             onTap: () => actionController.handleExport(context),
//           ),
//           const SizedBox(width: 8),
//           _actionButton(
//             title: 'Cancel',
//             icon: Icons.close_rounded,
//             color: const Color(0xFF64748B),
//             message: 'Cancelled',
//             onTap: () {
//               ScaffoldMessenger.of(context).showSnackBar(
//                 const SnackBar(content: Text('Cancelled')),
//               );
//               Navigator.pop(context);
//             },
//           ),
//           const SizedBox(width: 8),
//           _actionButton(
//             title: 'Save',
//             icon: Icons.check_rounded,
//             color: primaryBlue,
//             message: 'Court schedule sent for approval',
//             onTap: () => actionController.handleSave(
//               context: context,
//               selectedBranch: selectedBranch,
//               selectedSport: selectedSport,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _actionButton({
//     required String title,
//     required IconData icon,
//     required Color color,
//     required String message,
//     VoidCallback? onTap,
//   }) {
//     return Expanded(
//       child: InkWell(
//         borderRadius: BorderRadius.circular(14),
//         onTap: onTap ??
//                 () {
//               ScaffoldMessenger.of(context).showSnackBar(
//                 SnackBar(content: Text(message)),
//               );
//             },
//         child: Container(
//           height: 46,
//           decoration: BoxDecoration(
//             color: color.withOpacity(0.10),
//             borderRadius: BorderRadius.circular(14),
//             border: Border.all(color: color.withOpacity(0.24)),
//           ),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(icon, size: 18, color: color),
//               const SizedBox(width: 5),
//               Flexible(
//                 child: Text(
//                   title,
//                   overflow: TextOverflow.ellipsis,
//                   style: TextStyle(
//                     color: color,
//                     fontWeight: FontWeight.w800,
//                     fontSize: 12.5,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _scheduleClosureCard() {
//     final isClosure = closureType == 'Closure';
//
//     return _proCard(
//       title: 'Schedule Closure / Maintenance',
//       icon: Icons.build_circle_rounded,
//       usePrimaryGradient: true,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           DropdownButtonFormField<String>(
//             value: closureType,
//             decoration: _inputDecoration('Type'),
//             items: const [
//               DropdownMenuItem(
//                 value: 'Closure',
//                 child: Text('Closure'),
//               ),
//               DropdownMenuItem(
//                 value: 'Maintenance',
//                 child: Text('Maintenance'),
//               ),
//             ],
//             onChanged: (value) {
//               if (value == null) return;
//
//               setState(() {
//                 closureType = value;
//                 closureFromDateTime = '';
//                 closureToDateTime = '';
//                 closureNote = '';
//               });
//             },
//           ),
//
//           const SizedBox(height: 12),
//
//           TextFormField(
//             readOnly: true,
//             controller: TextEditingController(text: closureFromDateTime),
//             decoration: _inputDecoration(
//               isClosure ? 'Closure Date & Time' : 'From Date & Time',
//             ).copyWith(
//               suffixIcon: const Icon(Icons.calendar_month),
//             ),
//             onTap: () {
//               _pickDateTime(
//                 currentValue: closureFromDateTime,
//                 onSelected: (value) {
//                   setState(() {
//                     closureFromDateTime = value;
//                   });
//                 },
//               );
//             },
//           ),
//
//           if (!isClosure) ...[
//             const SizedBox(height: 12),
//             TextFormField(
//               readOnly: true,
//               controller: TextEditingController(text: closureToDateTime),
//               decoration: _inputDecoration('To Date & Time').copyWith(
//                 suffixIcon: const Icon(Icons.calendar_month),
//               ),
//               onTap: () {
//                 _pickDateTime(
//                   currentValue: closureToDateTime,
//                   onSelected: (value) {
//                     setState(() {
//                       closureToDateTime = value;
//                     });
//                   },
//                 );
//               },
//             ),
//           ],
//
//           const SizedBox(height: 12),
//
//           TextFormField(
//             initialValue: closureNote,
//             maxLines: 3,
//             decoration: _inputDecoration(
//               isClosure ? 'Closure Note' : 'Maintenance Note',
//             ),
//             onChanged: (value) {
//               closureNote = value;
//             },
//           ),
//
//           const SizedBox(height: 16),
//
//           Row(
//             children: [
//               Expanded(
//                 child: OutlinedButton(
//                   onPressed: () {
//                     setState(() {
//                       closureFromDateTime = '';
//                       closureToDateTime = '';
//                       closureNote = '';
//                     });
//                   },
//                   style: OutlinedButton.styleFrom(
//                     foregroundColor: isClosure
//                         ? const Color(0xFFDC2626)
//                         : const Color(0xFF64748B),
//                     side: BorderSide(
//                       color: isClosure
//                           ? const Color(0xFFDC2626)
//                           : const Color(0xFFCBD5E1),
//                     ),
//                     padding: const EdgeInsets.symmetric(vertical: 14),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(14),
//                     ),
//                   ),
//                   child: Text(isClosure ? 'Close' : 'Cancel'),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: ElevatedButton(
//                   onPressed: () {
//                     // TODO: save closure / maintenance payload
//                   },
//                   style: _primaryButtonStyle(),
//                   child: const Text('Save'),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//   Future<void> _pickDateTime({
//     required String currentValue,
//     required ValueChanged<String> onSelected,
//   }) async {
//     final initialDate = _parseDateTime(currentValue) ?? DateTime.now();
//
//     final pickedDate = await showDatePicker(
//       context: context,
//       initialDate: initialDate,
//       firstDate: DateTime(2020),
//       lastDate: DateTime(2100),
//     );
//
//     if (pickedDate == null) return;
//
//     final pickedTime = await showTimePicker(
//       context: context,
//       initialTime: TimeOfDay.fromDateTime(initialDate),
//     );
//
//     if (pickedTime == null) return;
//
//     final dateTime = DateTime(
//       pickedDate.year,
//       pickedDate.month,
//       pickedDate.day,
//       pickedTime.hour,
//       pickedTime.minute,
//     );
//
//     final formatted =
//         '${dateTime.year.toString().padLeft(4, '0')}-'
//         '${dateTime.month.toString().padLeft(2, '0')}-'
//         '${dateTime.day.toString().padLeft(2, '0')} '
//         '${dateTime.hour.toString().padLeft(2, '0')}:'
//         '${dateTime.minute.toString().padLeft(2, '0')}:00';
//
//     onSelected(formatted);
//   }
//
//   DateTime? _parseDateTime(String value) {
//     if (value.isEmpty) return null;
//
//     try {
//       return DateTime.parse(value.replaceFirst(' ', 'T'));
//     } catch (_) {
//       return null;
//     }
//   }
//   Widget _checkboxTile({
//     required bool value,
//     required String title,
//     required ValueChanged<bool?> onChanged,
//   }) {
//     return CheckboxListTile(
//       value: value,
//       dense: true,
//       contentPadding: EdgeInsets.zero,
//       activeColor: primaryBlue,
//       title: Text(
//         title,
//         style: const TextStyle(
//           color: darkText,
//           fontWeight: FontWeight.w600,
//         ),
//       ),
//       onChanged: onChanged,
//     );
//   }
//
//   Widget _subHeader({
//     required String title,
//     required IconData icon,
//   }) {
//     return Row(
//       children: [
//         Icon(icon, color: primaryBlue, size: 20),
//         const SizedBox(width: 8),
//         Text(
//           title,
//           style: const TextStyle(
//             fontSize: 16,
//             fontWeight: FontWeight.w800,
//             color: darkText,
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _sportIcon(String sportName) {
//     final name = sportName.toLowerCase().trim();
//
//     if (name.contains("basket")) {
//       return const Text("🏀", style: TextStyle(fontSize: 30));
//     } else if (name.contains("foot")) {
//       return const Text("⚽", style: TextStyle(fontSize: 30));
//     } else if (name.contains("tennis")) {
//       return const Text("🎾", style: TextStyle(fontSize: 30));
//     } else if (name.contains("cricket")) {
//       return const Text("🏏", style: TextStyle(fontSize: 30));
//     } else if (name.contains("badminton")) {
//       return const Text("🏸", style: TextStyle(fontSize: 30));
//     }
//
//     return const Icon(
//       Icons.sports,
//       size: 30,
//       color: primaryBlue,
//     );
//   }
//
//   InputDecoration _inputDecoration(String label) {
//     return InputDecoration(
//       labelText: label,
//       filled: true,
//       fillColor: const Color(0xFFF9FAFB),
//       labelStyle: const TextStyle(color: greyText),
//       border: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(14),
//         borderSide: const BorderSide(color: borderColor),
//       ),
//       enabledBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(14),
//         borderSide: const BorderSide(color: borderColor),
//       ),
//       focusedBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(14),
//         borderSide: const BorderSide(color: primaryBlue, width: 1.3),
//       ),
//       contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//     );
//   }
//
//   BoxDecoration _innerBoxDecoration() {
//     return BoxDecoration(
//       color: const Color(0xFFF8FAFC),
//       borderRadius: BorderRadius.circular(16),
//       border: Border.all(color: borderColor),
//     );
//   }
//
//   ButtonStyle _primaryButtonStyle() {
//     return ElevatedButton.styleFrom(
//       backgroundColor: primaryBlue,
//       foregroundColor: Colors.white,
//       elevation: 0,
//       padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(14),
//       ),
//       textStyle: const TextStyle(fontWeight: FontWeight.w800),
//     );
//   }
// }
//
// class CourtModel {
//   int? courtId;
//   String courtNumber;
//   String type;
//   String discount;
//   bool repeatSchedule;
//   bool repeatSlot;
//   bool breakAfterBooking;
//   String breakMinutes;
//   String maxPlayers;
//   String maxTeams;
//   String status;
//
//   List<ScheduleModel> schedules;
//   List<PrivilegeSlotModel> slots;
//
//   CourtModel({
//     this.courtId,
//     required this.courtNumber,
//     required this.type,
//     required this.discount,
//     required this.repeatSchedule,
//     required this.repeatSlot,
//     required this.breakAfterBooking,
//     required this.breakMinutes,
//     required this.maxPlayers,
//     required this.maxTeams,
//     required this.status,
//     required this.schedules,
//     required this.slots,
//   });
//
//   factory CourtModel.dummy(int courtNo) {
//     return CourtModel(
//       courtId: null,
//       courtNumber: courtNo.toString(),
//       type: 'Indoor',
//       discount: '10',
//       repeatSchedule: false,
//       repeatSlot: false,
//       breakAfterBooking: false,
//       breakMinutes: '15',
//       maxPlayers: '10',
//       maxTeams: '2',
//       status: 'Available',
//       schedules: [ScheduleModel.dummy()],
//       slots: [PrivilegeSlotModel.dummy()],
//     );
//   }
// }
//
// class ScheduleModel {
//   int? slotId;
//   String startDate;
//   String endDate;
//   List<DayTimeModel> days;
//
//   ScheduleModel({
//     this.slotId,
//     required this.startDate,
//     required this.endDate,
//     required this.days,
//   });
//
//   factory ScheduleModel.dummy() {
//     return ScheduleModel(
//       slotId: null,
//       startDate: '',
//       endDate: '',
//       days: [
//         DayTimeModel('Monday', '09:00', '18:00'),
//       ],
//     );
//   }
// }
//
// class DayTimeModel {
//   String day;
//   String startTime;
//   String endTime;
//
//   DayTimeModel(this.day, this.startTime, this.endTime);
// }
//
// class PrivilegeSlotModel {
//   int? slotId;
//   String day;
//   String startTime;
//   String endTime;
//
//   PrivilegeSlotModel({
//     this.slotId,
//     required this.day,
//     required this.startTime,
//     required this.endTime,
//   });
//
//   factory PrivilegeSlotModel.dummy() {
//     return PrivilegeSlotModel(
//       slotId: null,
//       day: 'Monday',
//       startTime: '07:00',
//       endTime: '08:00',
//     );
//   }
// }
