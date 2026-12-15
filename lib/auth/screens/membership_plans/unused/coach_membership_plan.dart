// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:smart_sports/auth/providers/auth_provider.dart';
// import 'package:smart_sports/auth/repository/auth_repository.dart';
// import 'package:smart_sports/auth/screens/auth_shell/auth_shell.dart';
// import 'package:smart_sports/auth/screens/payment/payment_method_page.dart';
// import 'package:smart_sports/common/models/api_models.dart';
//
// import '../../../../core/constants/registration_constants.dart';
// import '../../../../core/exceptions/api_exception.dart';
// import '../../../../core/services/storage_service.dart';
//
// class CoachMembershipPlan extends StatefulWidget {
//   const CoachMembershipPlan({super.key});
//
//   @override
//   State<CoachMembershipPlan> createState() => _CoachMembershipPlanState();
// }
//
// class _CoachMembershipPlanState extends State<CoachMembershipPlan> {
// bool _isFreeMembership = true;
// final AuthRepository _authRepository = AuthRepository();
// final StorageService _storageService = StorageService();
// bool _isLoadingServices = false;
// List<PaidService> _paidServices = [];
// // Privilege services and totals - dynamically populated from API
// final Map<String, bool> _selectedServices = {};

// Coach's clubs (from signup-getAllCoachClubs), used for Access Clubs
// List<CoachClubItem> _coachClubs = [];
// Map<int, String> _clubNamesMap = {}; // clubId -> clubName for chip labels
// bool _isLoadingClubs = false;
// String? _clubsError;
// bool _isRemovingCoachClub = false;
//
// bool _isSavingServices = false;
// String? _errorMessage;

// @override
// void initState() {
//   super.initState();
//   _storageService.saveString('user_role', 'coach');
// }

// double get _totalAmount {
//   double total = 0;
//   for (var service in _paidServices) {
//     final serviceKey = _getServiceKey(service.name);
//     if (_selectedServices[serviceKey] == true) {
//       total += service.amountValue;
//     }
//   }
//   return total;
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
//   if (normalized.contains('access_clubs') || normalized.contains('access clubs')) {
//     return 'access_clubs';
//   } else if (normalized.contains('access_members') ||
//       normalized.contains('access to members')) {
//     return 'access_members';
//   } else if (normalized.contains('coach_ratings') ||
//       normalized.contains('coach ratings')) {
//     return 'coach_ratings';
//   } else if (normalized.contains('events') || normalized.contains('tournaments')) {
//     return 'events_tournaments';
//   } else if (normalized.contains('branches')) {
//     return 'branches';
//   } else if (normalized.contains('users')) {
//     return 'users';
//   } else if (normalized.contains('forum')) {
//     return 'forum';
//   } else if (normalized.contains('slack')) {
//     return 'slack';
//   }
//
//   return normalized;
// }

/// Fetch paid services from API
// Future<void> _fetchPaidServices() async {
//   if (_isLoadingServices) return;
//
//   setState(() {
//     _isLoadingServices = true;
//     _errorMessage = null;
//   });
//
//   try {
//     final response = await _authRepository.getPaidServicesList('coach');
//
//     if (mounted) {
//       setState(() {
//         // need to update this later to show only active services
//         // _paidServices = response.data.where((service) => service.isServiceActive).toList();
//         _paidServices = response.data
//             .where((service) => service.isDeleted == 0)
//             .toList();
//         for (var service in _paidServices) {
//           final key = _getServiceKey(service.name);
//           if (!_selectedServices.containsKey(key)) {
//             _selectedServices[key] = false;
//           }
//         }
//         _isLoadingServices = false;
//       });
//     }
//   } on ApiException catch (e) {
//     if (mounted) {
//       setState(() {
//         _errorMessage = e.message;
//         _isLoadingServices = false;
//       });
//     }
//   } catch (e) {
//     if (mounted) {
//       setState(() {
//         _errorMessage = 'Failed to load services: ${e.toString()}';
//         _isLoadingServices = false;
//       });
//     }
//   }
// }

// /// Fetch coach's clubs when Access Clubs service is selected (uses coach_id from storage).
// Future<void> _fetchClubs() async {
//   if (_isLoadingClubs) return;
//
//   setState(() {
//     _isLoadingClubs = true;
//     _clubsError = null;
//   });
//
//   try {
//     final coachId = await _storageService.getInt('coach_id');
//     if (coachId == null) {
//       if (mounted) {
//         setState(() {
//           _coachClubs = [];
//           _clubsError = 'Coach not found. Complete registration first.';
//           _isLoadingClubs = false;
//         });
//       }
//       return;
//     }
//
//     final coachClubs = await _authRepository.getCoachClubs(coachId);
//     // Resolve club names for chip labels
//     final nameMap = <int, String>{};
//     try {
//       final clubListResponse = await _authRepository.getAllClubList();
//       for (final c in clubListResponse.data) {
//         nameMap[c.id] = c.clubName;
//       }
//     } catch (_) {
//       // Non-fatal: chips will show "Club id (sport_type)"
//     }
//
//     if (mounted) {
//       setState(() {
//         _coachClubs = coachClubs;
//         _clubNamesMap = nameMap;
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

// /// Remove a coach club (cancel on chip). Uses id from getCoachClubs data.
// Future<void> _removeCoachClub(int id) async {
//   if (_isRemovingCoachClub) return;
//   setState(() => _isRemovingCoachClub = true);
//   try {
//     await _authRepository.deleteCoachClub(id);
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Club removed.'), backgroundColor: Colors.green),
//       );
//       await _fetchClubs();
//     }
//   } on ApiException catch (e) {
//     if (mounted) {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
//     }
//   } catch (e) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Failed to remove club: ${e.toString()}'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   } finally {
//     if (mounted) setState(() => _isRemovingCoachClub = false);
//   }
// }

// double get _discountAmount => 20;
// double get _referralDiscount => 80;
// double get _grandTotal =>
//     (_totalAmount - _discountAmount - _referralDiscount).clamp(0.0, double.infinity);
// double get _taxAmount => (_grandTotal > 0 ? _grandTotal : 0) * 0.10;
// double get _finalAmount => (_grandTotal > 0 ? _grandTotal : 0) + _taxAmount;

// /// Get coach users count from selected "users" service
// int? _getCoachUsersCount() {
//   if (_selectedServices['users'] == true) {
//     // Return the user count shown in UI (4) or get from service if available
//     return 4; // Default value shown in UI
//   }
//   return null;
// }

/// Save optional paid services
// Future<void> _saveOptionalPaidServices() async {
//   // Get selected service IDs
//   final selectedServiceIds = <int>[];
//   for (var service in _paidServices) {
//     final serviceKey = _getServiceKey(service.name);
//     if (_selectedServices[serviceKey] == true) {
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
//   setState(() => _isSavingServices = true);
//
//   try {
//     final request = SaveOptionalPaidServicesRequest(
//       userRole: 'coach',
//       optionalServicesIds: selectedServiceIds,
//       coachUsersCount: _getCoachUsersCount(),
//     );
//
//     final response = await _authRepository.saveOptionalPaidServices(request);
//
//     if (mounted) {
//       setState(() => _isSavingServices = false);
//
//       // Always persist current role. Payment confirmation uses this value
//       // to route to the correct dashboard, so we must not keep stale roles.
//       await _storageService.saveString('user_role', 'coach');
//
//       // Extract subscription_id from response (required for Club/Branch)
//       final subscriptionId = response.data?['subscription_id']?.toString();
//
//       final container = ProviderScope.containerOf(context);
//       final paymentPage = PaymentMethodPage(
//         amount: _finalAmount,
//         subscriptionId: subscriptionId,
//       );
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) =>
//               UncontrolledProviderScope(container: container, child: paymentPage),
//         ),
//       );
//     }
//   } on ApiException catch (e) {
//     if (mounted) {
//       setState(() => _isSavingServices = false);
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Failed to save services: ${e.message}'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   } catch (e) {
//     if (mounted) {
//       setState(() => _isSavingServices = false);
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Failed to save services: ${e.toString()}'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }
// }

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
//       // leading: SizedBox(),
//       automaticallyImplyLeading: false,
//       // leading: Container(
//       //   margin: const EdgeInsets.all(8),
//       //   decoration: BoxDecoration(
//       //     color: Colors.white.withOpacity(0.2),
//       //     borderRadius: BorderRadius.circular(12),
//       //   ),
//       //   child: IconButton(
//       //     icon: const Icon(Icons.close, color: Colors.white),
//       //     onPressed: () => Navigator.pop(context),
//       //   ),
//       // ),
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
//
//           // Membership Type Selection
//           _buildMembershipTypeSelection(),
//           const SizedBox(height: 20),
//
//           // Free Membership Benefits
//           if (_isFreeMembership) _buildFreeMembershipBenefits(),
//
//           // Premium Services
//           if (!_isFreeMembership) _buildPremiumServices(),
//
//           const SizedBox(height: 32),
//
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
//           spreadRadius: 0,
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
//                   // Fetch paid services when privilege membership is selected
//                   if (_paidServices.isEmpty && !_isLoadingServices) {
//                     _fetchPaidServices();
//                   }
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
//           'With Free Membership, you will continue to use our following services:',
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
//               _BenefitRow(text: 'Access only to Clubs within your locality'),
//               _BenefitRow(text: 'Check Club Ratings and Reviews'),
//               _BenefitRow(text: 'Receive request for Coach from any Members'),
//               _BenefitRow(text: 'Track Sponsorship and Revenue Records'),
//               _BenefitRow(text: 'Readable Access to the forum discussion'),
//             ],
//           ),
//         ),
//         const SizedBox(height: 22),
//         const Text(
//           'With Free Membership, You Will Be Missing Our Following Services, However You Will Avail First XX Days Of Free Trial For All * Indicated Services.',
//           style: TextStyle(
//             fontSize: 15.3,
//             color: Colors.red,
//             fontWeight: FontWeight.w700,
//             height: 1.3,
//           ),
//         ),
//         SizedBox(height: 14),
//         CoachMobileMissingServicesList(),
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
//         else if (_errorMessage != null)
//           Container(
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.red[50],
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Colors.red[300]!),
//             ),
//             child: Row(
//               children: [
//                 Icon(Icons.error_outline, color: Colors.red[700]),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(_errorMessage!, style: TextStyle(color: Colors.red[700])),
//                 ),
//                 TextButton(onPressed: _fetchPaidServices, child: const Text('Retry')),
//               ],
//             ),
//           )
//         else if (_paidServices.isEmpty)
//           const Center(
//             child: Padding(
//               padding: EdgeInsets.all(20.0),
//               child: Text('No paid services available'),
//             ),
//           )
//         else ...[
//           // Build service options dynamically from API
//           ..._paidServices.map((service) {
//             final serviceKey = _getServiceKey(service.name);
//             final hasClubTypes = service.name.toLowerCase().contains('access clubs');
//             final isUsers =
//                 service.name.toLowerCase().contains('users') &&
//                 !service.name.toLowerCase().contains('access to members');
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
//               userCount: isUsers ? 4 : null,
//             );
//           }),
//
//           const SizedBox(height: 16),
//           _buildPricingSummary(),
//         ],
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
//   int? userCount,
// }) {
//   final isSelected = _selectedServices[key] ?? false;
//
//   return InkWell(
//     onTap: () {
//       setState(() {
//         _selectedServices[key] = !isSelected;
//       });
//
//       // Fetch coach's clubs when Access Clubs is selected
//       if (!isSelected && hasClubTypes) {
//         if (_coachClubs.isEmpty && !_isLoadingClubs) {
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
//               // Icon
//               _buildServiceIconWidget(key, imageUrl),
//               if (userCount != null)
//                 Padding(
//                   padding: const EdgeInsets.only(left: 4, top: 8),
//                   child: Text(
//                     '$userCount',
//                     style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
//                   ),
//                 ),
//               const SizedBox(width: 12),
//               // Title and Description
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       title,
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: Color(0xFF1E293B),
//                       ),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     const SizedBox(height: 6),
//                     Text(
//                       description,
//                       style: const TextStyle(
//                         fontSize: 12,
//                         color: Colors.red,
//                         height: 1.4,
//                       ),
//                       maxLines: 3,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 12),
//               // Price Section
//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.end,
//                 children: [
//                   const Text(
//                     'Monthly Fee',
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: Colors.grey,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     'USD ${price.toInt()}',
//                     style: const TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w700,
//                       color: Color(0xFF1E293B),
//                     ),
//                   ),
//                 ],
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
//             else if (_coachClubs.isEmpty)
//               const Padding(
//                 padding: EdgeInsets.all(8.0),
//                 child: Text(
//                   'No clubs in your plan',
//                   style: TextStyle(fontSize: 12, color: Colors.grey),
//                 ),
//               )
//             else
//               _buildCoachClubChips(),
//           ],
//         ],
//       ),
//     ),
//   );
// }

// Widget _getServiceIcon(String key) {
//   IconData icon;
//   Color color;
//
//   final normalizedKey = key.toLowerCase();
//
//   if (normalizedKey.contains('access_clubs') ||
//       normalizedKey.contains('access clubs')) {
//     icon = Icons.sports_soccer;
//     color = Colors.blue;
//   } else if (normalizedKey.contains('access_members') ||
//       normalizedKey.contains('access to members')) {
//     icon = Icons.people;
//     color = Colors.orange;
//   } else if (normalizedKey.contains('coach_ratings') ||
//       normalizedKey.contains('coach ratings')) {
//     icon = Icons.star;
//     color = Colors.green;
//   } else if (normalizedKey.contains('events') ||
//       normalizedKey.contains('tournaments')) {
//     icon = Icons.emoji_events;
//     color = Colors.amber;
//   } else if (normalizedKey.contains('branches')) {
//     icon = Icons.store;
//     color = Colors.blue;
//   } else if (normalizedKey.contains('users') &&
//       !normalizedKey.contains('access to members')) {
//     icon = Icons.people_outline;
//     color = Colors.blue;
//   } else if (normalizedKey.contains('forum')) {
//     icon = Icons.forum;
//     color = Colors.blue;
//   } else if (normalizedKey.contains('slack')) {
//     icon = Icons.notifications;
//     color = Colors.purple;
//   } else {
//     icon = Icons.help;
//     color = Colors.grey;
//   }
//
//   return Container(
//     padding: const EdgeInsets.all(10),
//     decoration: BoxDecoration(
//       color: color.withOpacity(0.1),
//       borderRadius: BorderRadius.circular(8),
//     ),
//     child: Icon(icon, color: color, size: 28),
//   );
// }

// /// Coach's Access Clubs: chips with cancel to remove (data from getCoachClubs).
// Widget _buildCoachClubChips() {
//   return Padding(
//     padding: const EdgeInsets.all(8.0),
//     child: Wrap(
//       spacing: 8,
//       runSpacing: 8,
//       children: [for (final item in _coachClubs) _buildCoachClubChip(item)],
//     ),
//   );
// }
//
// Widget _buildCoachClubChip(CoachClubItem item) {
//   final label =
//       '${_clubNamesMap[item.clubId] ?? 'Club ${item.clubId}'} (${item.sportType})';
//   return Container(
//     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//     decoration: BoxDecoration(
//       color: const Color(0xFF8BB6D9).withOpacity(0.15),
//       borderRadius: BorderRadius.circular(16),
//       border: Border.all(color: const Color(0xFF8BB6D9), width: 1),
//     ),
//     child: Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 12,
//             color: Color(0xFF1E293B),
//             fontWeight: FontWeight.w500,
//           ),
//         ),
//         const SizedBox(width: 6),
//         if (!_isRemovingCoachClub)
//           GestureDetector(
//             onTap: () => _removeCoachClub(item.id),
//             child: Icon(Icons.cancel, size: 18, color: Colors.grey[700]),
//           )
//         else
//           const SizedBox(
//             width: 18,
//             height: 18,
//             child: CircularProgressIndicator(strokeWidth: 2),
//           ),
//       ],
//     ),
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
//                 setState(() => _isSavingServices = true);
//                 try {
//                   // 1. Choose Membership Type API Call
//                   await _authRepository.chooseMembershipType(
//                     ChooseMembershipTypeRequest(
//                       membershipType: _isFreeMembership ? 'Free' : 'Paid',
//                     ),
//                   );
//
//                   if (!mounted) return;
//
//                   if (_isFreeMembership) {
//                     // Always persist current role to avoid stale redirects.
//                     await _storageService.saveString('user_role', 'coach');
//                     await _storageService.remove(
//                       RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
//                     );
//                     await _storageService.remove(
//                       RegistrationConstants.KEY_REGISTRATION_STEP,
//                     );
//                     await _storageService.remove(RegistrationConstants.KEY_TEMP_ROLE);
//
//                     if (mounted) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(
//                           content: Text('Free membership activated'),
//                           backgroundColor: Colors.green,
//                         ),
//                       );
//
//                       setState(() => _isSavingServices = false);
//
//                       // Navigate to Sign In page
//                       Navigator.of(context).pushAndRemoveUntil(
//                         MaterialPageRoute(
//                           builder: (_) => const AuthShell(initialIndex: 0),
//                         ),
//                         (route) => false, // Remove all previous routes
//                       );
//                     }
//                   } else {
//                     // Save optional paid services before navigating to payment
//                     // verify saveOptionalPaidServices handles its own loading state
//                     await _saveOptionalPaidServices();
//                   }
//                 } on ApiException catch (e) {
//                   if (mounted) {
//                     setState(() => _isSavingServices = false);
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       SnackBar(content: Text(e.message), backgroundColor: Colors.red),
//                     );
//                   }
//                 } catch (e) {
//                   if (mounted) {
//                     setState(() => _isSavingServices = false);
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       SnackBar(
//                         content: Text('An error occurred: ${e.toString()}'),
//                         backgroundColor: Colors.red,
//                       ),
//                     );
//                   }
//                 }
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.black,
//                 padding: const EdgeInsets.symmetric(vertical: 16),
//                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//               ),
//               child: _isSavingServices
//                   ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(
//                         strokeWidth: 2,
//                         valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                       ),
//                     )
//                   : Text(
//                       _isFreeMembership ? 'Submit' : 'Next',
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

// class CoachFreeMembershipBenefits extends StatelessWidget {
//   const CoachFreeMembershipBenefits({super.key});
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
//             'With Free Membership, you will continue to use our following services:',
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
//                 _BenefitRow(text: 'Access only to Clubs within your locality'),
//                 _BenefitRow(text: 'Check Club Ratings and Reviews'),
//                 _BenefitRow(text: 'Receive request for Coach from any Members'),
//                 _BenefitRow(text: 'Track Sponsorship and Revenue Records'),
//                 _BenefitRow(text: 'Readable Access to the forum discussion'),
//               ],
//             ),
//           ),
//           SizedBox(height: 22),
//           Text(
//             'With Free Membership, You Will Be Missing Our Following Services, However You Will Avail First XX Days Of Free Trial For All * Indicated Services.',
//             style: TextStyle(
//               fontSize: 15.3,
//               color: Colors.red,
//               fontWeight: FontWeight.w700,
//               height: 1.3,
//             ),
//           ),
//           SizedBox(height: 14),
//           CoachMobileMissingServicesList(),
//         ],
//       ),
//     );
//   }
// }

// class CoachMobileMissingServicesList extends StatelessWidget {
//   const CoachMobileMissingServicesList({super.key});
//   @override
//   Widget build(BuildContext context) {
//     final List<_MobileMissingService> missing = [
//       _MobileMissingService(
//         emoji: '🏀',
//         name: 'Access To Any Clubs',
//         description:
//             'You will be able to access any clubs in our platform to promote your Coach activity.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         emoji: '👥',
//         name: 'Access To Members',
//         description:
//             'You will be able to promote your coach activities to any members, corporate offices, reach out to merchandisers for promotion and free lancers for support.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         emoji: '✅',
//         name: 'Unlock Coach Ratings',
//         description:
//             'You Will Be Able To Unlock Coach Ratings To Select Your Preferred Coach.',
//       ),
//       _MobileMissingService(
//         emoji: '🏆',
//         name: 'Events & Tournaments & Avail Sponsorship',
//         description:
//             'In paid membership you can schedule your own events & tournaments. You can also get access to other events & tournaments scheduled and appeal for the promotion and sponsorship.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         emoji: '👥',
//         name: 'Access To Multiple Users',
//         description:
//             'You will be able to add and provide access to additional internal users to the application to support and manage your business.',
//       ),
//       _MobileMissingService(
//         emoji: '💬',
//         name: 'Forum Discussion',
//         description:
//             'You will be able to post the stories as owner in Forum Discussion, your club stories like Tournaments, group play, match results etc with photographs can be posted.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         emoji: '✳',
//         name: 'Slack Mobile Notifications',
//         description:
//             'Various alerts like your Booking, Tournaments, etc can be received with the Business User Membership only.',
//         hasTrial: true,
//       ),
//     ];
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: List.generate(missing.length, (i) {
//         final item = missing[i];
//         return Container(
//           margin: EdgeInsets.only(bottom: 15),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(item.emoji, style: const TextStyle(fontSize: 20)),
//                   const SizedBox(width: 15),
//                   Expanded(
//                     child: Row(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Expanded(
//                           child: Text.rich(
//                             TextSpan(
//                               text: item.name,
//                               style: const TextStyle(
//                                 fontWeight: FontWeight.w700,
//                                 fontSize: 15,
//                                 color: Colors.black,
//                               ),
//                               children: [
//                                 if (item.hasTrial)
//                                   const TextSpan(
//                                     text: ' *',
//                                     style: TextStyle(
//                                       color: Colors.red,
//                                       fontSize: 17,
//                                       fontWeight: FontWeight.w700,
//                                     ),
//                                   ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 5),
//               Padding(
//                 padding: const EdgeInsets.only(left: 35, right: 2),
//                 child: Text(
//                   item.description,
//                   style: const TextStyle(
//                     fontSize: 13,
//                     color: Color(0xFF222E40),
//                     height: 1.39,
//                     fontWeight: FontWeight.w400,
//                   ),
//                   textAlign: TextAlign.start,
//                 ),
//               ),
//             ],
//           ),
//         );
//       }),
//     );
//   }
// }

// /// Bottom sheet content: full club list with tap-to-toggle selection.
// class _ViewAllClubsSheet extends StatefulWidget {
//   final List<Club> clubs;
//   final Set<int> selectedClubIds;
//
//   const _ViewAllClubsSheet({required this.clubs, required this.selectedClubIds});
//
//   @override
//   State<_ViewAllClubsSheet> createState() => _ViewAllClubsSheetState();
// }

// class _ViewAllClubsSheetState extends State<_ViewAllClubsSheet> {
//   late Set<int> _selectedIds;
//
//   @override
//   void initState() {
//     super.initState();
//     _selectedIds = Set<int>.from(widget.selectedClubIds);
//   }
//
//   void _toggle(int clubId) {
//     setState(() {
//       if (_selectedIds.contains(clubId)) {
//         _selectedIds.remove(clubId);
//       } else {
//         _selectedIds.add(clubId);
//       }
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return DraggableScrollableSheet(
//       initialChildSize: 0.6,
//       minChildSize: 0.3,
//       maxChildSize: 0.95,
//       expand: false,
//       builder: (context, scrollController) {
//         return Column(
//           children: [
//             Padding(
//               padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
//               child: Row(
//                 children: [
//                   const Text(
//                     'Select clubs',
//                     style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
//                   ),
//                   const Spacer(),
//                   Text(
//                     '${_selectedIds.length} selected',
//                     style: TextStyle(fontSize: 13, color: Colors.grey[600]),
//                   ),
//                   const SizedBox(width: 12),
//                   TextButton(
//                     onPressed: () => Navigator.of(context).pop(_selectedIds),
//                     child: const Text('Done'),
//                   ),
//                 ],
//               ),
//             ),
//             const Divider(height: 1),
//             Expanded(
//               child: ListView.builder(
//                 controller: scrollController,
//                 padding: const EdgeInsets.all(16),
//                 itemCount: widget.clubs.length,
//                 itemBuilder: (context, index) {
//                   final club = widget.clubs[index];
//                   final isSelected = _selectedIds.contains(club.id);
//                   return Material(
//                     color: Colors.transparent,
//                     child: InkWell(
//                       onTap: () => _toggle(club.id),
//                       borderRadius: BorderRadius.circular(12),
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
//                         child: Row(
//                           children: [
//                             Icon(
//                               isSelected
//                                   ? Icons.check_circle
//                                   : Icons.radio_button_unchecked,
//                               size: 22,
//                               color: isSelected ? const Color(0xFF8BB6D9) : Colors.grey,
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: Text(
//                                 club.clubName,
//                                 style: TextStyle(
//                                   fontSize: 15,
//                                   fontWeight: isSelected
//                                       ? FontWeight.w600
//                                       : FontWeight.w500,
//                                   color: isSelected
//                                       ? const Color(0xFF1E293B)
//                                       : Colors.grey[800],
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }
// }

// class _MobileMissingService {
//   final String emoji;
//   final String name;
//   final String description;
//   final bool hasTrial;
//   const _MobileMissingService({
//     required this.emoji,
//     required this.name,
//     required this.description,
//     this.hasTrial = false,
//   });
// }
