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
// class ClubMembershipPlan extends StatefulWidget {
//   const ClubMembershipPlan({super.key});
//
//   @override
//   State<ClubMembershipPlan> createState() => _ClubMembershipPlanState();
// }
//
// class _ClubMembershipPlanState extends State<ClubMembershipPlan> {
// bool _isFreeMembership = true;
// final AuthRepository _authRepository = AuthRepository();
// final StorageService _storageService = StorageService();
// bool _isLoadingServices = false;
// List<PaidService> _paidServices = [];
/// Selection state: service id -> selected (only services from API are shown and selectable)
// final Map<int, bool> _selectedServices = {};

// @override
// void initState() {
//   super.initState();
//   // Fetch services to get their IDs
//   _fetchPaidServices();
// }

/// Fetch paid services from API to get service IDs
// Future<void> _fetchPaidServices() async {
//   if (_isLoadingServices) return;
//
//   setState(() {
//     _isLoadingServices = true;
//   });
//
//   try {
//     final response = await _authRepository.getPaidServicesList('club');
//
//     if (mounted) {
//       setState(() {
//         _paidServices = response.data
//             .where((service) => service.isDeleted == 0)
//             .toList();
//         _isLoadingServices = false;
//       });
//     }
//   } catch (e) {
//     if (mounted) {
//       setState(() {
//         _isLoadingServices = false;
//       });
//       // Silently fail - we'll use hardcoded mapping if API fails
//     }
//   }
// }

// /// Get club users count (default to 4 if users service is selected)
// int? _getClubUsersCount() {
//   // Check if any service related to users is selected
//   // For now, return null as club doesn't have a specific users service
//   // This can be updated based on actual requirements
//   return null;
// }

/// Save optional paid services
// Future<void> _saveOptionalPaidServices() async {
//   // Selected service IDs come directly from API-driven selection map
//   final selectedServiceIds = _selectedServices.entries
//       .where((e) => e.value == true)
//       .map((e) => e.key)
//       .toList();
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
//     final request = SaveOptionalPaidServicesRequest(
//       userRole: 'club',
//       optionalServicesIds: selectedServiceIds,
//       clubUsersCount: _getClubUsersCount(),
//     );
//
//     final response = await _authRepository.saveOptionalPaidServices(request);
//
//     if (mounted) {
//       setState(() => _isLoadingServices = false);
//
//       // // Save role to storage if not already saved
//       // final roleStr = await _storageService.getString('user_role');
//       // if (roleStr == null || roleStr.isEmpty) {
//       //   await _storageService.saveString('user_role', 'club');
//       // }
//
//       // Extract subscription_id from response (required for Club/Branch)
//       final subscriptionId = response.data?['subscription_id']?.toString();
//
//       // Ensure payment page has provider scope (fixes blank screen when pushed from non-Consumer context)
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
//   for (final service in _paidServices) {
//     if (_selectedServices[service.id] == true) {
//       total += service.amountValue;
//     }
//   }
//   return total;
// }

// double get _discountAmount => 20;
//
// double get _referralDiscount => 80;

// double get _grandTotal =>
//     (_totalAmount - _discountAmount - _referralDiscount).clamp(0.0, double.infinity);

// double get _taxAmount => _grandTotal * 0.10;

// double get _finalAmount => _grandTotal + _taxAmount;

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
//           // Pricing Summary (only for premium)
//           if (!_isFreeMembership) _buildPricingSummary(),
//
//           const SizedBox(height: 32),
//
//           // Bottom Navigation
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
//               _BenefitRow(text: 'Maintain Club Schedule'),
//               _BenefitRow(text: 'Check Club Ratings and Reviews'),
//               _BenefitRow(text: 'Receive Bookings from Members'),
//               _BenefitRow(
//                 text: 'Receive Monthly Revenues for Booking Through Our Platform',
//               ),
//               _BenefitRow(text: 'Subscription of Coach to the Club'),
//               _BenefitRow(text: 'Readable Access to the Forum Discussion'),
//             ],
//           ),
//         ),
//         const SizedBox(height: 22),
//         const Text(
//           'With Free Membership, You Will Be Missing Our Following Services,\nHowever You Will Avail First XX Days Of Free Trial For All * Indicated Services.',
//           style: TextStyle(
//             fontSize: 15.3,
//             color: Colors.red,
//             fontWeight: FontWeight.w700,
//             height: 1.3,
//           ),
//         ),
//         SizedBox(height: 14),
//         // Mobile-optimized missing services list
//         MobileMissingClubServicesList(),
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
//         // Show only API-fetched services; empty/loading state when none
//         if (_isLoadingServices && _paidServices.isEmpty)
//           const Padding(
//             padding: EdgeInsets.symmetric(vertical: 32),
//             child: Center(
//               child: Column(
//                 children: [
//                   SizedBox(
//                     width: 32,
//                     height: 32,
//                     child: CircularProgressIndicator(strokeWidth: 2),
//                   ),
//                   SizedBox(height: 12),
//                   Text(
//                     'Loading plans…',
//                     style: TextStyle(
//                       fontSize: 14,
//                       color: Colors.grey,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           )
//         else if (_paidServices.isEmpty)
//           Padding(
//             padding: const EdgeInsets.symmetric(vertical: 32),
//             child: Center(
//               child: Column(
//                 children: [
//                   Icon(Icons.inbox_outlined, size: 48, color: Colors.grey[400]),
//                   const SizedBox(height: 12),
//                   Text(
//                     'No plans available',
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.grey[700],
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     'There are no paid services for your role at the moment.',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(fontSize: 13, color: Colors.grey[600]),
//                   ),
//                 ],
//               ),
//             ),
//           )
//         else
//           ..._paidServices.map((service) => _buildServiceOptionFromApi(service)),
//       ],
//     ),
//   );
// }

// Widget _buildServiceOptionFromApi(PaidService service) {
//   final isSelected = _selectedServices[service.id] ?? false;
//   final description = service.description2 ?? service.description1 ?? '';
//
//   return InkWell(
//     onTap: () {
//       setState(() {
//         _selectedServices[service.id] = !isSelected;
//       });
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
//               _buildServiceIconWidget(service.name, service.imageUrl),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       service.name,
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: Color(0xFF1E293B),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 12),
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
//                     'USD ${service.amountValue.toInt()}',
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
//           if (description.isNotEmpty) ...[
//             const SizedBox(height: 8),
//             Text(description, style: const TextStyle(fontSize: 12, color: Colors.red)),
//           ],
//         ],
//       ),
//     ),
//   );
// }

// Widget _buildServiceIconWidget(String name, String? imageUrl) {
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
//         errorBuilder: (context, e, stack) => _getServiceIconForName(name),
//       ),
//     );
//   }
//   return _getServiceIconForName(name);
// }
//
// Widget _getServiceIconForName(String name) {
//   final lower = name.toLowerCase();
//   IconData icon = Icons.help;
//   Color color = Colors.grey;
//   if (lower.contains('forum')) {
//     icon = Icons.forum;
//     color = Colors.blue;
//   } else if (lower.contains('slack') || lower.contains('notification')) {
//     icon = Icons.notifications;
//     color = Colors.purple;
//   } else if (lower.contains('event') || lower.contains('tournament')) {
//     icon = Icons.emoji_events;
//     color = Colors.amber;
//   } else if (lower.contains('priority') || lower.contains('booking')) {
//     icon = Icons.calendar_today;
//     color = Colors.green;
//   } else if (lower.contains('discount')) {
//     icon = Icons.local_offer;
//     color = Colors.red;
//   } else if (lower.contains('coach') || lower.contains('rating')) {
//     icon = Icons.star;
//     color = Colors.orange;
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
//     margin: const EdgeInsets.symmetric(horizontal: 16),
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

// List<Widget> _buildBenefitsList(List<String> benefits, Color color) {
//   return benefits
//       .map(
//         (benefit) => Padding(
//           padding: const EdgeInsets.only(bottom: 8),
//           child: Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text(
//                 '• ',
//                 style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//               ),
//               Expanded(
//                 child: Text(
//                   benefit,
//                   style: TextStyle(fontSize: 14, color: color, height: 1.4),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       )
//       .toList();
// }

// List<Widget> _buildPremiumFeaturesList() {
//   final features = [
//     {
//       'icon': Icons.calendar_today,
//       'title': 'Priority Booking Slot For Designated Clubs',
//       'subtitle':
//           'You Can Only Get Bookings For Available Slots. However, We Also Have Reserved Slots For Paid Members Where Priority Is Given To The Business Users Only.',
//       'color': Colors.green,
//     },
//     {
//       'icon': Icons.local_offer,
//       'title': 'Special Discounts On Court Bookings & Avail Sponsorship',
//       'subtitle':
//           'Club Offered Special Discounts Will Be Available For The Court Booking. You Can Also Avail Any Sponsorship If Available.',
//       'color': Colors.red,
//     },
//     {
//       'icon': Icons.star,
//       'title': 'Unlock Coach Ratings',
//       'subtitle':
//           'You Will Be Able To Unlock Coach Ratings To Select Your Preferred Coach.',
//       'color': Colors.orange,
//     },
//     {
//       'icon': Icons.emoji_events,
//       'title': 'Scheduling Events & Tournaments & Avail Sponsorship',
//       'subtitle':
//           'You will be able to schedule events and tournaments, avail sponsorship if available and promote the same to all members, corporate, coaches and merchandisers.',
//       'color': Colors.amber,
//     },
//     {
//       'icon': Icons.forum,
//       'title': 'Forum Discussion',
//       'subtitle':
//           'We Have Forum Discussion In The Platform Which Is Only Accessible To The Business Users. Moreover, Your Club Stories Like Tournaments, Group Play, Match Results Etc With Photographs Can Only Be Stored With Business User Membership.',
//       'color': Colors.blue,
//     },
//     {
//       'icon': Icons.notifications,
//       'title': 'Slack Mobile Notifications',
//       'subtitle':
//           'Various Alerts Like Your Booking, Tournaments, Etc Can Be Received With The Business User Membership Only.',
//       'color': Colors.purple,
//     },
//   ];
//
//   return features
//       .map(
//         (feature) => Container(
//           margin: const EdgeInsets.only(bottom: 12),
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             color: Colors.grey[50],
//             borderRadius: BorderRadius.circular(8),
//             border: Border.all(color: Colors.grey[200]!),
//           ),
//           child: Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: (feature['color'] as Color).withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Icon(
//                   feature['icon'] as IconData,
//                   color: feature['color'] as Color,
//                   size: 20,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       children: [
//                         Expanded(
//                           child: Text(
//                             feature['title'] as String,
//                             style: const TextStyle(
//                               fontSize: 14,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                         const Text(
//                           '*',
//                           style: TextStyle(
//                             fontSize: 16,
//                             color: Colors.red,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       feature['subtitle'] as String,
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.grey[600],
//                         height: 1.3,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       )
//       .toList();
// }

// Widget _buildBottomNavigation() {
//   return Padding(
//     padding: const EdgeInsets.symmetric(horizontal: 16),
//     child: Row(
//       children: [
//         Expanded(
//           child: OutlinedButton(
//             onPressed: () => ProviderScope.containerOf(
//               context,
//             ).read(authStateProvider.notifier).signOut(),
//             style: OutlinedButton.styleFrom(
//               padding: const EdgeInsets.symmetric(vertical: 16),
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//               side: const BorderSide(color: Colors.grey),
//             ),
//             child: const Text(
//               'Cancel',
//               style: TextStyle(
//                 fontSize: 16,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.grey,
//               ),
//             ),
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: OutlinedButton(
//             onPressed: () => ProviderScope.containerOf(
//               context,
//             ).read(authStateProvider.notifier).signOut(),
//             style: OutlinedButton.styleFrom(
//               padding: const EdgeInsets.symmetric(vertical: 16),
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//               side: const BorderSide(color: Colors.grey),
//             ),
//             child: const Text(
//               'Back',
//               style: TextStyle(
//                 fontSize: 16,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.grey,
//               ),
//             ),
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: ElevatedButton(
//             onPressed: () async {
//               // Prevent proceeding on paid path until plans are loaded or when no plans available
//               if (!_isFreeMembership && _paidServices.isEmpty) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text(
//                       _isLoadingServices
//                           ? 'Please wait, loading plans…'
//                           : 'No plans available to select.',
//                     ),
//                     backgroundColor: Colors.orange,
//                   ),
//                 );
//                 return;
//               }
//
//               // Set loading state
//               setState(() => _isLoadingServices = true);
//
//               try {
//                 // 1. Choose Membership Type API Call
//                 await _authRepository.chooseMembershipType(
//                   ChooseMembershipTypeRequest(
//                     membershipType: _isFreeMembership ? 'Free' : 'Paid',
//                   ),
//                 );
//
//                 if (!mounted) return;
//
//                 // 2. Handle specific flow based on choice
//                 if (_isFreeMembership) {
//                   // Complete registration for free membership
//                   setState(() => _isLoadingServices = false);
//                   _showRegistrationComplete();
//                 } else {
//                   // Save optional paid services before navigating to payment
//                   // verify saveOptionalPaidServices handles its own loading state correctly
//                   // or we might need to reset it here if it doesn't set it immediately
//                   await _saveOptionalPaidServices();
//                 }
//               } on ApiException catch (e) {
//                 if (mounted) {
//                   setState(() => _isLoadingServices = false);
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     SnackBar(content: Text(e.message), backgroundColor: Colors.red),
//                   );
//                 }
//               } catch (e) {
//                 if (mounted) {
//                   setState(() => _isLoadingServices = false);
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     SnackBar(
//                       content: Text('An error occurred: ${e.toString()}'),
//                       backgroundColor: Colors.red,
//                     ),
//                   );
//                 }
//               }
//             },
//             style: ElevatedButton.styleFrom(
//               backgroundColor: Colors.black,
//               padding: const EdgeInsets.symmetric(vertical: 16),
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//             ),
//             child: _isLoadingServices
//                 ? const SizedBox(
//                     width: 20,
//                     height: 20,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                     ),
//                   )
//                 : Text(
//                     _isFreeMembership ? 'Submit' : 'Submit',
//                     style: const TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.white,
//                     ),
//                   ),
//           ),
//         ),
//       ],
//     ),
//   );
// }

//   void _showRegistrationComplete() async {
//     // Save role to storage if not already saved
//     final roleStr = await _storageService.getString('user_role');
//     if (roleStr == null || roleStr.isEmpty) {
//       await _storageService.saveString('user_role', 'club');
//     }
//     // Clear stale registration keys so login routing is not confused
//     await _storageService.remove(RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP);
//     await _storageService.remove(RegistrationConstants.KEY_REGISTRATION_STEP);
//     await _storageService.remove(RegistrationConstants.KEY_TEMP_ROLE);
//
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Registration Complete!'),
//         content: const Text('Your free membership has been activated successfully.'),
//         actions: [
//           TextButton(
//             onPressed: () {
//               Navigator.of(context).pop(); // Close dialog
//               if (!context.mounted) return;
//               Navigator.of(context).pushAndRemoveUntil(
//                 MaterialPageRoute(builder: (_) => const AuthShell(initialIndex: 0)),
//                 (route) => false, // Remove all previous routes
//               );
//             },
//             child: const Text('OK'),
//           ),
//         ],
//       ),
//     );
//   }
// }

// /// A helper row widget for the benefit points
// class _BenefitRow extends StatelessWidget {
//   final String text;
//
//   const _BenefitRow({required this.text});
//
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

// /// A helper row widget for missing services
// class _MissingRow extends StatelessWidget {
//   final String text;
//   final String detail;
//   final bool hasAsterisk;
//
//   const _MissingRow({required this.text, required this.detail, this.hasAsterisk = false});
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 13),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               const Icon(Icons.close, size: 18, color: Colors.red),
//               const SizedBox(width: 7),
//               Expanded(
//                 child: Row(
//                   children: [
//                     Flexible(
//                       child: Text(
//                         text,
//                         style: const TextStyle(
//                           fontWeight: FontWeight.w600,
//                           color: Colors.red,
//                           fontSize: 14,
//                         ),
//                       ),
//                     ),
//                     if (hasAsterisk)
//                       const Padding(
//                         padding: EdgeInsets.symmetric(horizontal: 2),
//                         child: Text(
//                           '*',
//                           style: TextStyle(
//                             fontWeight: FontWeight.bold,
//                             color: Colors.red,
//                             fontSize: 16,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           Padding(
//             padding: const EdgeInsets.only(left: 33, top: 3),
//             child: Text(
//               detail,
//               style: const TextStyle(
//                 fontSize: 12,
//                 color: Colors.black54,
//                 fontWeight: FontWeight.w400,
//                 height: 1.35,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class ClubFreeMembershipBenefits extends StatelessWidget {
//   const ClubFreeMembershipBenefits({super.key});
//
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
//                 _BenefitRow(text: 'Maintain Club Schedule'),
//                 _BenefitRow(text: 'Check Club Ratings and Reviews'),
//                 _BenefitRow(text: 'Receive Bookings from Members'),
//                 _BenefitRow(
//                   text: 'Receive Monthly Revenues for Booking Through Our Platform',
//                 ),
//                 _BenefitRow(text: 'Subscription of Coach to the Club'),
//                 _BenefitRow(text: 'Readable Access to the Forum Discussion'),
//               ],
//             ),
//           ),
//           SizedBox(height: 22),
//           Text(
//             'With Free Membership, You Will Be Missing Our Following Services,\nHowever You Will Avail First XX Days Of Free Trial For All * Indicated Services.',
//             style: TextStyle(
//               fontSize: 15.3,
//               color: Colors.red,
//               fontWeight: FontWeight.w700,
//               height: 1.3,
//             ),
//           ),
//           SizedBox(height: 14),
//           MobileMissingClubServicesList(),
//         ],
//       ),
//     );
//   }
// }

// class MobileMissingClubServicesList extends StatelessWidget {
//   const MobileMissingClubServicesList({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     final List<_MobileMissingService> missing = [
//       _MobileMissingService(
//         emoji: '🧑‍🤝‍🧑',
//         name: 'Access To Members',
//         description:
//             'You will be able to promote your club to the members of your club locality, corporate offices, reach out to merchandisers for promotion and free lancers for support.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         emoji: '🟢',
//         name: 'Unlock Coach Ratings',
//         description:
//             'You Will Be Able To Unlock Coach Ratings To Select Your Preferred Coach.',
//       ),
//       _MobileMissingService(
//         emoji: '🏆',
//         name: 'Scheduling Events & Tournaments',
//         description:
//             'You will be able to schedule events and tournaments/matches and promote the same to all members, corporates, coaches and merchandisers.',
//         hasTrial: true,
//       ),
//       _MobileMissingService(
//         emoji: '🧑‍🤝‍🧑🏢',
//         name: 'Registering And Configuring Multiple Branches',
//         description:
//             'In a paid membership you can register multiple branches of your club.',
//       ),
//       _MobileMissingService(
//         emoji: '🧑‍💻',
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
//         emoji: '📲',
//         name: 'Slack Mobile Notifications',
//         description:
//             'Various alerts like your Booking, Tournaments, etc can be received on your mobile device in slack app.',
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
//                               style: TextStyle(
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

// class _MobileMissingService {
//   final String emoji;
//   final String name;
//   final String description;
//   final bool hasTrial;
//
//   const _MobileMissingService({
//     required this.emoji,
//     required this.name,
//     required this.description,
//     this.hasTrial = false,
//   });
// }
