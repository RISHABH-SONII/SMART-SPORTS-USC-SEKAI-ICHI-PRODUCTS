// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:smart_sports/auth/providers/auth_provider.dart';
// import 'package:smart_sports/auth/repository/auth_repository.dart';
// import 'package:smart_sports/auth/screens/auth_shell/auth_shell.dart';
// import 'package:smart_sports/auth/screens/payment/payment_method_page.dart';
// import 'package:smart_sports/common/models/api_models.dart';
// import 'package:smart_sports/shared/widgets/form/club_selection_sheet_with_search.dart';
//
// import '../../../../../onboarding/screens/onboarding_screen.dart';
// import '../../../../core/constants/registration_constants.dart';
// import '../../../../core/exceptions/api_exception.dart';
// import '../../../../core/services/storage_service.dart';
//
// class MemberMembershipPlan extends StatefulWidget {
//   const MemberMembershipPlan({super.key});
//   @override
//   State<MemberMembershipPlan> createState() => _MemberMembershipPlanState();
// }
//
// class _MemberMembershipPlanState extends State<MemberMembershipPlan> {
// bool _isFreeMembership = true;
// final AuthRepository _authRepository = AuthRepository();
// final StorageService _storageService = StorageService();
// bool _isLoadingServices = false;
// List<PaidService> _paidServices = [];
//
// // Privilege services and totals - dynamically populated from API
// final Map<String, bool> _selectedServices = {};

// Priority Booking: selected clubs (from API, like merchandiser Access Clubs)
// List<Club> _clubs = [];
// final Set<int> _selectedClubIds = {};
// bool _isLoadingClubs = false;
// String? _clubsError;

// @override
// void initState() {
//   super.initState();
//   _storageService.saveString('user_role', 'member');
//   _fetchPaidServices();
// }

// /// Map service name to key for selectedServices map
// String _getServiceKey(String serviceName) {
//   final normalized = serviceName
//       .toLowerCase()
//       .replaceAll(' ', '_')
//       .replaceAll('&', '')
//       .replaceAll('(', '')
//       .replaceAll(')', '');
//
//   if (normalized.contains('priority_booking')) {
//     return 'priority_booking';
//   } else if (normalized.contains('avail_discounts')) {
//     return 'avail_discounts';
//   } else if (normalized.contains('coach_ratings')) {
//     return 'coach_ratings';
//   } else if (normalized.contains('events') || normalized.contains('tournaments')) {
//     return 'events_tournaments';
//   } else if (normalized.contains('forum')) {
//     return 'forum';
//   } else if (normalized.contains('slack')) {
//     return 'slack';
//   }
//
//   return normalized;
// }

// /// Fetch paid services from API
// Future<void> _fetchPaidServices() async {
//   if (_isLoadingServices) return;
//
//   setState(() {
//     _isLoadingServices = true;
//   });
//
//   try {
//     final response = await _authRepository.getPaidServicesList('member');
//
//     if (mounted) {
//       setState(() {
//         _paidServices = response.data
//             .where((service) => service.isDeleted == 0)
//             .toList();
//
//         // Initialize selected services map
//         for (var service in _paidServices) {
//           final key = _getServiceKey(service.name);
//           if (!_selectedServices.containsKey(key)) {
//             _selectedServices[key] = false;
//           }
//         }
//
//         _isLoadingServices = false;
//       });
//     }
//   } catch (e) {
//     if (mounted) {
//       setState(() {
//         _isLoadingServices = false;
//       });
//     }
//   }
// }

// /// Fetch clubs list when Priority Booking service is selected
// Future<void> _fetchClubs() async {
//   if (_isLoadingClubs) return;
//
//   setState(() {
//     _isLoadingClubs = true;
//     _clubsError = null;
//   });
//
//   try {
//     final response = await _authRepository.getAllClubList();
//
//     if (mounted) {
//       setState(() {
//         _clubs = response.data;
//         _isLoadingClubs = false;
//       });
//     }
//   } on ApiException catch (e) {
//     if (mounted) {
//       setState(() {
//         _clubsError = e.message;
//         _isLoadingClubs = false;
//       });
//     }
//   } catch (e) {
//     if (mounted) {
//       setState(() {
//         _clubsError = 'Failed to load clubs: ${e.toString()}';
//         _isLoadingClubs = false;
//       });
//     }
//   }
// }

// /// Save optional paid services
// Future<void> _saveOptionalPaidServices() async {
//   // Get selected service IDs
//   final selectedServiceIds = <int>[];
//   for (var service in _paidServices) {
//     final key = _getServiceKey(service.name);
//     if (_selectedServices[key] == true) {
//       selectedServiceIds.add(service.id);
//     }
//   }
//
//   if (selectedServiceIds.isEmpty) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('Please select at least one service'),
//         backgroundColor: Colors.orange,
//       ),
//     );
//     return;
//   }
//
//   setState(() => _isLoadingServices = true);
//
//   try {
//     // 1. Choose Membership Type (Step 3)
//     final membershipTypeRequest = ChooseMembershipTypeRequest(
//       membershipType: _isFreeMembership ? 'Free' : 'Paid',
//     );
//
//     await _authRepository.chooseMembershipType(membershipTypeRequest);
//
//     // 2. Save Optional Paid Services (if any selected or if Paid membership)
//     // Even if Free, we might want to save empty services or skip?
//     // Assuming if Free, we might just proceed, but the backend flow might expect this call?
//     // User prompt: "{{base_url}}/api/save-optional-paid-services".
//     // If Paid, we definitely save services.
//
//     dynamic response; // Declare response here to be accessible later
//
//     if (!_isFreeMembership) {
//       final serviceRequest = SaveOptionalPaidServicesRequest(
//         userRole: 'member',
//         optionalServicesIds: selectedServiceIds,
//         memberClubIds: _selectedClubIds.isEmpty ? null : _selectedClubIds.toList(),
//       );
//
//       response = await _authRepository.saveOptionalPaidServices(serviceRequest);
//
//       // Handle response (navigate to payment etc.)
//       // For now, retaining existing navigation logic which assumes success
//     } else {
//       // If Free, maybe navigate directly?
//       // Need to check where to go. Usually Dashboard.
//       // Or if backend requires saveOptionalPaidServices even for free (with empty list)?
//       // I'll assume for Free we can just finish or call save with empty list if the API requires it to close the loop.
//       // Let's call it with empty list to be safe if that's the pattern, or just proceed.
//       // Given I don't have explicit instruction for Free flow, I will assume setting MembershipType 'Free' is enough,
//       // OR checking if `saveOptionalPaidServices` is needed.
//       // I'll skip `saveOptionalPaidServices` for Free for now unless testing fails.
//     }
//
//     if (mounted) {
//       setState(() => _isLoadingServices = false);
//
//       await _storageService.saveString('user_role', 'member');
//
//       if (_isFreeMembership) {
//         await _storageService.remove(RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP);
//         await _storageService.remove(RegistrationConstants.KEY_REGISTRATION_STEP);
//         await _storageService.remove(RegistrationConstants.KEY_TEMP_ROLE);
//         // Free Membership: Navigate to Sign In page
//         Navigator.pushAndRemoveUntil(
//           context,
//           MaterialPageRoute(builder: (context) => const AuthShell(initialIndex: 0)),
//           (route) => false,
//         );
//       } else {
//         // Paid Membership: Navigate to Payment
//         if (response != null && response.success) {
//           // Extract subscription_id from response
//           final subscriptionId = response.data?['subscription_id']?.toString();
//
//           final container = ProviderScope.containerOf(context);
//           final paymentPage = PaymentMethodPage(
//             amount: _finalAmount,
//             subscriptionId: subscriptionId,
//           );
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (context) =>
//                   UncontrolledProviderScope(container: container, child: paymentPage),
//             ),
//           );
//         }
//       }
//     }
//   } on ApiException catch (e) {
//     if (mounted) {
//       setState(() => _isLoadingServices = false);
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Failed to save services: ${e.message}'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   } catch (e) {
//     if (mounted) {
//       setState(() => _isLoadingServices = false);
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Failed to save services: ${e.toString()}'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }
// }

// double get _totalAmount {
//   double total = 0;
//   for (var service in _paidServices) {
//     final key = _getServiceKey(service.name);
//     if (_selectedServices[key] == true) {
//       total += service.amountValue;
//     }
//   }
//   return total;
// }

// double get _discountAmount => 20;
// double get _referralDiscount => 80;
// double get _grandTotal =>
//     (_totalAmount - _discountAmount - _referralDiscount).clamp(0.0, double.infinity);
// double get _taxAmount => (_grandTotal > 0 ? _grandTotal : 0) * 0.10;
// double get _finalAmount => (_grandTotal > 0 ? _grandTotal : 0) + _taxAmount;

// @override
// Widget build(BuildContext context) {
//   return Scaffold(
//     backgroundColor: const Color(0xFFF8FAFC),
//     appBar: AppBar(
//       backgroundColor: Colors.transparent,
//       elevation: 0,
//       flexibleSpace: Container(
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//         ),
//       ),
//       automaticallyImplyLeading: false,
//       title: const Text(
//         'Membership Details',
//         style: TextStyle(
//           color: Colors.white,
//           fontSize: 22,
//           fontWeight: FontWeight.w700,
//         ),
//       ),
//       centerTitle: true,
//     ),
//     body: SingleChildScrollView(
//       child: Column(
//         children: [
//           const SizedBox(height: 20),
//           _buildMembershipTypeSelection(),
//           const SizedBox(height: 20),
//           if (_isFreeMembership) _buildFreeMembershipBenefits(),
//           if (!_isFreeMembership) _buildPremiumServices(),
//           const SizedBox(height: 32),
//           _buildBottomNavigation(),
//           const SizedBox(height: 20),
//         ],
//       ),
//     ),
//   );
// }

// Widget _buildMembershipTypeSelection() {
//   return Container(
//     margin: const EdgeInsets.symmetric(horizontal: 16),
//     decoration: BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(20),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.black.withOpacity(0.08),
//           blurRadius: 20,
//           offset: const Offset(0, 8),
//         ),
//       ],
//     ),
//     child: Column(
//       children: [
//         Row(
//           children: [
//             Expanded(
//               child: GestureDetector(
//                 onTap: () {
//                   setState(() {
//                     _isFreeMembership = true;
//                   });
//                 },
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(vertical: 16),
//                   decoration: BoxDecoration(
//                     color: _isFreeMembership ? Colors.grey[300] : Colors.white,
//                     borderRadius: BorderRadius.only(
//                       topLeft: const Radius.circular(16),
//                       bottomLeft: _isFreeMembership
//                           ? Radius.zero
//                           : const Radius.circular(16),
//                     ),
//                   ),
//                   child: const Text(
//                     'FREE MEMBERSHIP',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.black87,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             Expanded(
//               child: GestureDetector(
//                 onTap: () {
//                   setState(() {
//                     _isFreeMembership = false;
//                   });
//                 },
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(vertical: 16),
//                   decoration: BoxDecoration(
//                     color: !_isFreeMembership ? Colors.black : Colors.white,
//                     borderRadius: BorderRadius.only(
//                       topRight: const Radius.circular(16),
//                       bottomRight: !_isFreeMembership
//                           ? Radius.zero
//                           : const Radius.circular(16),
//                     ),
//                   ),
//                   child: Text(
//                     'PRIVILEGE MEMBERSHIP',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w600,
//                       color: !_isFreeMembership ? Colors.white : Colors.black87,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     ),
//   );
// }

// Widget _buildFreeMembershipBenefits() {
//   return Container(
//     margin: const EdgeInsets.symmetric(horizontal: 16),
//     padding: const EdgeInsets.all(20),
//     decoration: BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(16),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.black.withOpacity(0.05),
//           blurRadius: 10,
//           offset: const Offset(0, 2),
//         ),
//       ],
//     ),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'With Free Membership, You Will Continue To Use Our Following Services.',
//           style: TextStyle(
//             fontSize: 16,
//             fontWeight: FontWeight.w600,
//             color: Colors.green,
//           ),
//         ),
//         const SizedBox(height: 18),
//         Padding(
//           padding: const EdgeInsets.only(left: 2.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: const [
//               _BenefitRow(
//                 text: 'Select Your Employer And Use Corporate Health Benefits',
//               ),
//               _BenefitRow(text: 'Check Club Ratings And Reviews'),
//               _BenefitRow(text: 'Reserve Your Court For Any Sport Clubs'),
//               _BenefitRow(text: 'Receive Events And Tournaments Information\'s'),
//               _BenefitRow(text: 'Find A Coach Available For The Club'),
//               _BenefitRow(
//                 text: 'Track Your Utilization Records With Financial Investments',
//               ),
//               _BenefitRow(
//                 text:
//                     'Find Merchandisers Or Freelancer For Your Sport Utilities/Accessories.',
//               ),
//               _BenefitRow(text: 'Readable Access To The Forum Discussion'),
//             ],
//           ),
//         ),
//         const SizedBox(height: 22),
//         const Text(
//           'With Free Membership, You Will Be Missing Our Following Services, However You Will Avail First XX Days Of Free Trial For All * Indicated Services.',
//           style: TextStyle(
//             fontSize: 14,
//             color: Colors.red,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         const SizedBox(height: 14),
//         MemberMobileMissingServicesList(),
//       ],
//     ),
//   );
// }

// Widget _buildPremiumServices() {
//   return Container(
//     margin: const EdgeInsets.symmetric(horizontal: 16),
//     padding: const EdgeInsets.all(20),
//     decoration: BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(16),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.black.withOpacity(0.05),
//           blurRadius: 10,
//           offset: const Offset(0, 2),
//         ),
//       ],
//     ),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Container(
//           width: double.infinity,
//           padding: const EdgeInsets.symmetric(vertical: 12),
//           decoration: BoxDecoration(
//             color: const Color(0xFF8BB6D9),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: const Text(
//             'Optional Paid Services',
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               color: Colors.white,
//               fontSize: 16,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//         ),
//         const SizedBox(height: 20),
//
//         if (_isLoadingServices)
//           const Center(
//             child: Padding(
//               padding: EdgeInsets.all(20.0),
//               child: CircularProgressIndicator(),
//             ),
//           )
//         else if (_paidServices.isEmpty)
//           const Center(
//             child: Padding(
//               padding: EdgeInsets.all(20.0),
//               child: Text('No paid services available'),
//             ),
//           )
//         else
//           ..._paidServices.map((service) {
//             final serviceKey = _getServiceKey(service.name);
//             // Check if service has club types (Priority Booking)
//             final hasClubTypes = serviceKey == 'priority_booking';
//
//             return _buildServiceOption(
//               serviceKey,
//               service.name,
//               (service.description2?.isNotEmpty ?? false)
//                   ? service.description2!
//                   : (service.description1 ?? ''),
//               service.amountValue,
//               imageUrl: service.imageUrl,
//               hasClubTypes: hasClubTypes,
//             );
//           }),
//
//         const SizedBox(height: 16),
//         _buildPricingSummary(),
//       ],
//     ),
//   );
// }

// Widget _buildServiceIconWidget(String key, String? imageUrl) {
//   if (imageUrl != null && imageUrl.isNotEmpty) {
//     return Container(
//       // padding: const EdgeInsets.all(8),
//       // decoration: BoxDecoration(
//       //   color: Colors.grey.shade100,
//       //   borderRadius: BorderRadius.circular(8),
//       // ),
//       child: Image.network(
//         imageUrl,
//         width: 32,
//         height: 32,
//         fit: BoxFit.contain,
//         errorBuilder: (context, e, stack) => _getServiceIcon(key),
//       ),
//     );
//   }
//   return _getServiceIcon(key);
// }

// Widget _buildServiceOption(
//   String key,
//   String title,
//   String description,
//   double price, {
//   String? imageUrl,
//   bool hasClubTypes = false,
// }) {
//   final isSelected = _selectedServices[key] ?? false;
//
//   return InkWell(
//     onTap: () {
//       setState(() {
//         _selectedServices[key] = !isSelected;
//       });
//
//       // Fetch clubs when Priority Booking is selected
//       if (!isSelected && hasClubTypes) {
//         if (_clubs.isEmpty && !_isLoadingClubs) {
//           _fetchClubs();
//         }
//       }
//     },
//     borderRadius: BorderRadius.circular(12),
//     child: Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         border: Border.all(
//           color: isSelected ? const Color(0xFF8BB6D9) : Colors.grey[300]!,
//           width: isSelected ? 2 : 1,
//         ),
//         borderRadius: BorderRadius.circular(12),
//         color: isSelected ? const Color(0xFF8BB6D9).withOpacity(0.05) : Colors.white,
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               _buildServiceIconWidget(key, imageUrl),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Expanded(
//                           child: Text(
//                             title,
//                             style: const TextStyle(
//                               fontSize: 16,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 8),
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.end,
//                           children: [
//                             const Text(
//                               'Monthly Fee',
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 color: Colors.grey,
//                                 fontWeight: FontWeight.w500,
//                               ),
//                             ),
//                             const SizedBox(height: 2),
//                             Text(
//                               'USD ${price.toInt()}',
//                               style: const TextStyle(
//                                 fontSize: 16,
//                                 fontWeight: FontWeight.w700,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 8),
//                     Text(
//                       description,
//                       style: const TextStyle(
//                         fontSize: 12,
//                         color: Colors.red,
//                         height: 1.4,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           if (hasClubTypes && isSelected) ...[
//             const SizedBox(height: 16),
//             if (_isLoadingClubs)
//               const Padding(
//                 padding: EdgeInsets.all(8.0),
//                 child: Center(child: CircularProgressIndicator()),
//               )
//             else if (_clubsError != null)
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: Colors.red[50],
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Row(
//                   children: [
//                     Icon(Icons.error_outline, size: 16, color: Colors.red[700]),
//                     const SizedBox(width: 8),
//                     Expanded(
//                       child: Text(
//                         _clubsError!,
//                         style: TextStyle(fontSize: 12, color: Colors.red[700]),
//                       ),
//                     ),
//                     TextButton(
//                       onPressed: _fetchClubs,
//                       child: const Text('Retry', style: TextStyle(fontSize: 12)),
//                     ),
//                   ],
//                 ),
//               )
//             else if (_clubs.isEmpty)
//               const Padding(
//                 padding: EdgeInsets.all(8.0),
//                 child: Text(
//                   'No clubs available',
//                   style: TextStyle(fontSize: 12, color: Colors.grey),
//                 ),
//               )
//             else ...[
//               InkWell(
//                 onTap: () {
//                   showModalBottomSheet<void>(
//                     context: context,
//                     isScrollControlled: true,
//                     shape: const RoundedRectangleBorder(
//                       borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//                     ),
//                     builder: (ctx) => ClubSelectionSheetWithSearch(
//                       clubs: _clubs,
//                       initialSelectedIds: Set<int>.from(_selectedClubIds),
//                       onDone: (selectedIds) {
//                         setState(() {
//                           _selectedClubIds.clear();
//                           _selectedClubIds.addAll(selectedIds);
//                         });
//                       },
//                     ),
//                   );
//                 },
//                 borderRadius: BorderRadius.circular(12),
//                 child: Container(
//                   width: double.infinity,
//                   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//                   decoration: BoxDecoration(
//                     color: Colors.grey.shade50,
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: Colors.grey.shade300),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.sports_soccer_outlined,
//                         size: 22,
//                         color: Colors.grey.shade600,
//                       ),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Text(
//                           _selectedClubIds.isEmpty
//                               ? 'Select clubs'
//                               : '${_selectedClubIds.length} club${_selectedClubIds.length == 1 ? '' : 's'} selected',
//                           style: TextStyle(
//                             fontSize: 15,
//                             color: _selectedClubIds.isEmpty
//                                 ? Colors.grey.shade600
//                                 : Colors.black87,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ),
//                       Icon(
//                         Icons.arrow_drop_down,
//                         size: 24,
//                         color: Colors.grey.shade600,
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//               if (_selectedClubIds.isNotEmpty) ...[
//                 const SizedBox(height: 12),
//                 Wrap(
//                   spacing: 8,
//                   runSpacing: 8,
//                   clipBehavior: Clip.none,
//                   children: [
//                     for (final id in _selectedClubIds)
//                       ..._clubs
//                           .where((c) => c.id == id)
//                           .map((club) => _buildClubChip(club)),
//                   ],
//                 ),
//               ],
//             ],
//           ],
//         ],
//       ),
//     ),
//   );
// }

// Widget _buildClubChip(Club club) {
//   return Stack(
//     clipBehavior: Clip.none,
//     children: [
//       Container(
//         margin: const EdgeInsets.only(top: 6, right: 6),
//         padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(20),
//           border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
//         ),
//         child: Text(
//           club.clubName,
//           style: const TextStyle(
//             fontSize: 12,
//             fontWeight: FontWeight.w500,
//             color: Color(0xFF1E293B),
//           ),
//         ),
//       ),
//       Positioned(
//         right: 0,
//         top: 0,
//         child: GestureDetector(
//           onTap: () {
//             setState(() => _selectedClubIds.remove(club.id));
//           },
//           child: Container(
//             width: 16,
//             height: 16,
//             decoration: const BoxDecoration(
//               color: Color(0xFFDC2626),
//               shape: BoxShape.circle,
//             ),
//             child: const Center(
//               child: Icon(Icons.close, size: 10, color: Colors.white),
//             ),
//           ),
//         ),
//       ),
//     ],
//   );
// }

// Widget _getServiceIcon(String key) {
//   IconData icon;
//   Color color;
//   switch (key) {
//     case 'priority_booking':
//       icon = Icons.calendar_today;
//       color = Colors.green;
//       break;
//     case 'avail_discounts':
//       icon = Icons.local_offer;
//       color = Colors.red;
//       break;
//     case 'coach_ratings':
//       icon = Icons.star;
//       color = Colors.orange;
//       break;
//     case 'events_tournaments':
//       icon = Icons.emoji_events;
//       color = Colors.amber;
//       break;
//     case 'forum':
//       icon = Icons.forum;
//       color = Colors.blue;
//       break;
//     case 'slack':
//       icon = Icons.notifications;
//       color = Colors.purple;
//       break;
//     default:
//       icon = Icons.help;
//       color = Colors.grey;
//       break;
//   }
//   return Container(
//     padding: const EdgeInsets.all(10),
//     decoration: BoxDecoration(
//       color: color.withOpacity(0.1),
//       borderRadius: BorderRadius.circular(8),
//     ),
//     child: Icon(icon, color: color, size: 28),
//   );
// }

// Widget _buildPricingSummary() {
//   return Container(
//     margin: const EdgeInsets.only(top: 8),
//     decoration: BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(16),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.black.withOpacity(0.05),
//           blurRadius: 10,
//           offset: const Offset(0, 2),
//         ),
//       ],
//     ),
//     child: ClipRRect(
//       // borderRadius: BorderRadius.circular(16),
//       child: Column(
//         children: [
//           _buildPriceRow(
//             'NET TOTAL AMOUNT TO PAY:',
//             _totalAmount,
//             Colors.grey[800]!,
//             false,
//           ),
//           const SizedBox(height: 3),
//           _buildPriceRow('DISCOUNT AMOUNT:', _discountAmount, Colors.red, true),
//           const SizedBox(height: 3),
//           _buildPriceRow('DISCOUNT FOR REFERRAL:', _referralDiscount, Colors.red, true),
//           const SizedBox(height: 3),
//           _buildPriceRow(
//             'GRAND TOTAL AMOUNT TO PAY:',
//             _grandTotal,
//             Colors.grey[800]!,
//             false,
//           ),
//           const SizedBox(height: 3),
//           _buildPriceRow(
//             'CONSUMPTION TAX AMOUNT (10%):',
//             _taxAmount,
//             Colors.grey[800]!,
//             false,
//           ),
//           const SizedBox(height: 3),
//           _buildPriceRow(
//             'TOTAL AMOUNT INCLUDING TAX:',
//             _finalAmount,
//             Colors.green,
//             false,
//           ),
//         ],
//       ),
//     ),
//   );
// }

// Widget _buildPriceRow(String label, double amount, Color color, bool isDiscount) {
//   final Color amountTextColor = isDiscount ? Colors.red : Colors.black87;
//   return LayoutBuilder(
//     builder: (context, constraints) {
//       final isNarrow = constraints.maxWidth < 360;
//       return Container(
//         padding: EdgeInsets.symmetric(horizontal: isNarrow ? 10.0 : 16.0, vertical: 14),
//         decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
//         child: Row(
//           children: [
//             Expanded(
//               child: Text(
//                 label,
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: isNarrow ? 11.0 : 13.0,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//             SizedBox(width: isNarrow ? 8 : 12),
//             Container(
//               padding: EdgeInsets.symmetric(
//                 horizontal: isNarrow ? 8.0 : 12.0,
//                 vertical: 8,
//               ),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Text(
//                     'USD',
//                     style: TextStyle(
//                       color: amountTextColor,
//                       fontSize: isNarrow ? 11.0 : 13.0,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                   SizedBox(width: isNarrow ? 4 : 8),
//                   Text(
//                     '${amount.toInt()}',
//                     style: TextStyle(
//                       color: amountTextColor,
//                       fontSize: isNarrow ? 13.0 : 15.0,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       );
//     },
//   );
// }

//   Widget _buildBottomNavigation() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: Row(
//         children: [
//           Expanded(
//             child: OutlinedButton(
//               onPressed: () => ProviderScope.containerOf(
//                 context,
//               ).read(authStateProvider.notifier).signOut(),
//               style: OutlinedButton.styleFrom(
//                 padding: const EdgeInsets.symmetric(vertical: 16),
//                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//                 side: const BorderSide(color: Colors.grey),
//               ),
//               child: const Text(
//                 'Cancel',
//                 style: TextStyle(
//                   fontSize: 16,
//                   fontWeight: FontWeight.w600,
//                   color: Colors.grey,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: OutlinedButton(
//               onPressed: () => ProviderScope.containerOf(
//                 context,
//               ).read(authStateProvider.notifier).signOut(),
//               style: OutlinedButton.styleFrom(
//                 padding: const EdgeInsets.symmetric(vertical: 16),
//                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//                 side: const BorderSide(color: Colors.grey),
//               ),
//               child: const Text(
//                 'Back',
//                 style: TextStyle(
//                   fontSize: 16,
//                   fontWeight: FontWeight.w600,
//                   color: Colors.grey,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: ElevatedButton(
//               onPressed: () async {
//                 if (_isFreeMembership) {
//                   setState(() => _isLoadingServices = true);
//                   try {
//                     // 1. Choose Membership Type API Call
//                     await _authRepository.chooseMembershipType(
//                       ChooseMembershipTypeRequest(membershipType: 'Free'),
//                     );
//
//                     if (!mounted) return;
//
//                     await _storageService.saveString('user_role', 'member');
//
//                     if (mounted) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(
//                           content: Text('Free membership activated'),
//                           backgroundColor: Colors.green,
//                         ),
//                       );
//
//                       setState(() => _isLoadingServices = false);
//
//                       // Navigate to member dashboard
//                       final dashboard = const OnboardingScreen();
//                       Navigator.of(context).pushAndRemoveUntil(
//                         MaterialPageRoute(builder: (_) => dashboard),
//                         (route) => false, // Remove all previous routes
//                       );
//                     }
//                   } on ApiException catch (e) {
//                     if (mounted) {
//                       setState(() => _isLoadingServices = false);
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         SnackBar(content: Text(e.message), backgroundColor: Colors.red),
//                       );
//                     }
//                   } catch (e) {
//                     if (mounted) {
//                       setState(() => _isLoadingServices = false);
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         SnackBar(
//                           content: Text('An error occurred: ${e.toString()}'),
//                           backgroundColor: Colors.red,
//                         ),
//                       );
//                     }
//                   }
//                 } else {
//                   // Save optional paid services before navigating to payment
//                   await _saveOptionalPaidServices();
//                 }
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.black,
//                 padding: const EdgeInsets.symmetric(vertical: 16),
//                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//               ),
//               child: _isLoadingServices
//                   ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(
//                         strokeWidth: 2,
//                         valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                       ),
//                     )
//                   : Text(
//                       _isFreeMembership ? 'Submit' : 'Submit',
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.white,
//                       ),
//                     ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _BenefitRow extends StatelessWidget {
//   final String text;
//   const _BenefitRow({required this.text});
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 10),
//       child: Row(
//         children: [
//           const Icon(Icons.check, size: 18, color: Colors.green),
//           const SizedBox(width: 7),
//           Expanded(
//             child: Text(
//               text,
//               style: const TextStyle(
//                 fontSize: 14,
//                 color: Colors.black87,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class MemberFreeMembershipBenefits extends StatelessWidget {
//   const MemberFreeMembershipBenefits({super.key});
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.05),
//             blurRadius: 10,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: const Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'With Free Membership, You Will Continue To Use Our Following Services.',
//             style: TextStyle(
//               fontSize: 16,
//               fontWeight: FontWeight.w600,
//               color: Colors.green,
//             ),
//           ),
//           SizedBox(height: 18),
//           Padding(
//             padding: EdgeInsets.only(left: 2.0),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 _BenefitRow(
//                   text: 'Select Your Employer And Use Corporate Health Benefits',
//                 ),
//                 _BenefitRow(text: 'Check Club Ratings And Reviews'),
//                 _BenefitRow(text: 'Reserve Your Court For Any Sport Clubs'),
//                 _BenefitRow(text: 'Receive Events And Tournaments Information\'s'),
//                 _BenefitRow(text: 'Find A Coach Available For The Club'),
//                 _BenefitRow(
//                   text: 'Track Your Utilization Records With Financial Investments',
//                 ),
//                 _BenefitRow(
//                   text:
//                       'Find Merchandisers Or Freelancer For Your Sport Utilities/Accessories.',
//                 ),
//                 _BenefitRow(text: 'Readable Access To The Forum Discussion'),
//               ],
//             ),
//           ),
//           SizedBox(height: 22),
//           Text(
//             'With Free Membership, You Will Be Missing Our Following Services, However You Will Avail First XX Days Of Free Trial For All * Indicated Services.',
//             style: TextStyle(
//               fontSize: 14,
//               color: Colors.red,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           SizedBox(height: 14),
//           MemberMobileMissingServicesList(),
//         ],
//       ),
//     );
//   }
// }

// class MemberMobileMissingServicesList extends StatelessWidget {
//   const MemberMobileMissingServicesList({super.key});
//   @override
//   Widget build(BuildContext context) {
//     final List<_MobileMissingService> missing = [
//       _MobileMissingService(
//         icon: Icons.calendar_today,
//         iconColor: Colors.green,
//         name: 'Priority Booking Slot For Designated Clubs',
//         description:
//             'You Can Only Get Bookings For Available Slots. However, We Also Have Reserved Slots For Paid Members Where Priority Is Given To The Business Users Only.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         icon: Icons.local_offer,
//         iconColor: Colors.red,
//         name: 'Special Discounts On Court Bookings & Avail Sponsorship',
//         description:
//             'Club Offered Special Discounts Will Be Available For The Court Booking. You Can Also Avail Any Sponsorship If Available.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         icon: Icons.star,
//         iconColor: Colors.green,
//         name: 'Unlock Coach Ratings',
//         description:
//             'You Will Be Able To Unlock Coach Ratings To Select Your Preferred Coach.',
//         hasTrial: false,
//       ),
//       _MobileMissingService(
//         icon: Icons.emoji_events,
//         iconColor: Colors.amber,
//         name: 'Scheduling Events & Tournaments & Avail Sponsorship',
//         description:
//             'You will be able to schedule events and tournaments, avail sponsorship\'s if available and promote the same to all members, corporate, coaches and merchandisers.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         icon: Icons.forum,
//         iconColor: Colors.blue,
//         name: 'Forum Discussion',
//         description:
//             'We Have Forum Discussion In The Platform Which Is Only Accessible To The Business Users. Moreover, Your Club Stories Like Tournaments, Group Play, Match Results Etc With Photographs Can Only Be Stored With Business User Membership.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         icon: Icons.notifications,
//         iconColor: Colors.purple,
//         name: 'Slack Mobile Notifications',
//         description:
//             'Various Alerts Like Your Booking, Tournaments, Etc Can Be Received With The Business User Membership Only.',
//         hasTrial: true,
//       ),
//     ];
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: List.generate(missing.length, (i) {
//         final item = missing[i];
//         return Container(
//           margin: const EdgeInsets.only(bottom: 15),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(8),
//                     decoration: BoxDecoration(
//                       color: item.iconColor.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Icon(item.icon, color: item.iconColor, size: 20),
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text.rich(
//                           TextSpan(
//                             text: item.name,
//                             style: const TextStyle(
//                               fontWeight: FontWeight.w700,
//                               fontSize: 15,
//                               color: Colors.black,
//                             ),
//                             children: [
//                               if (item.hasTrial)
//                                 const TextSpan(
//                                   text: ' *',
//                                   style: TextStyle(
//                                     color: Colors.red,
//                                     fontSize: 17,
//                                     fontWeight: FontWeight.w700,
//                                   ),
//                                 ),
//                             ],
//                           ),
//                         ),
//                         const SizedBox(height: 5),
//                         Text(
//                           item.description,
//                           style: const TextStyle(
//                             fontSize: 13,
//                             color: Color(0xFF222E40),
//                             height: 1.39,
//                             fontWeight: FontWeight.w400,
//                           ),
//                           textAlign: TextAlign.start,
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         );
//       }),
//     );
//   }
// }

// class _MobileMissingService {
//   final IconData icon;
//   final Color iconColor;
//   final String name;
//   final String description;
//   final bool hasTrial;
//   const _MobileMissingService({
//     required this.icon,
//     required this.iconColor,
//     required this.name,
//     required this.description,
//     this.hasTrial = false,
//   });
// }
