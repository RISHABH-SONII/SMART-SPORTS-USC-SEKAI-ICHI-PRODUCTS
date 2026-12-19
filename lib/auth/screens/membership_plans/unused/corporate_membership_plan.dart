// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:smart_sports/auth/providers/auth_provider.dart';
// import 'package:smart_sports/auth/repository/auth_repository.dart';
// import 'package:smart_sports/auth/screens/auth_shell/auth_shell.dart';
// import 'package:smart_sports/common/models/api_models.dart';
//
// import '../../../../core/constants/registration_constants.dart';
// import '../../../../core/exceptions/api_exception.dart';
// import '../../../../core/services/storage_service.dart';
//
// class CorporateMembershipPlan extends StatefulWidget {
//   const CorporateMembershipPlan({super.key});
//   @override
//   State<CorporateMembershipPlan> createState() => _CorporateMembershipPlanState();
// }
//
// class _CorporateMembershipPlanState extends State<CorporateMembershipPlan> {
// bool _isFreeMembership = true;
// final AuthRepository _authRepository = AuthRepository();
// final StorageService _storageService = StorageService();
// bool _isLoadingServices = false;
// List<PaidService> _paidServices = [];
// String? _errorMessage;
//
// // Paid services selection (privilege membership)
// final Map<String, bool> _selectedServices = {};

// @override
// void initState() {
//   super.initState();
//   _storageService.saveString('user_role', 'corporate');
//   _fetchPaidServices();
// }

// /// Map service name to key for selectedServices map
// String _getServiceKey(String serviceName) {
//   // Normalize service name to key format
//   final normalized = serviceName
//       .toLowerCase()
//       .replaceAll(' ', '_')
//       .replaceAll('&', '')
//       .replaceAll('(', '')
//       .replaceAll(')', '');
//
//   if (normalized.contains('coach_ratings') || normalized.contains('coach ratings')) {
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
//     _errorMessage = null;
//   });
//
//   try {
//     final response = await _authRepository.getPaidServicesList('corporate');
//
//     if (mounted) {
//       setState(() {
//         _paidServices = response.data
//             .where((service) => service.isDeleted == 0)
//             .toList();
//
//         // Initialize selectedServices map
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
//     final request = SaveOptionalPaidServicesRequest(
//       userRole: 'corporate',
//       optionalServicesIds: selectedServiceIds,
//     );
//
//     final response = await _authRepository.saveOptionalPaidServices(request);
//
//     if (mounted) {
//       setState(() => _isLoadingServices = false);
//
//       // Always save role to storage so post-payment routing is correct
//       await _storageService.saveString('user_role', 'corporate');
//
//       // Extract subscription_id from response (if present)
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
// double get _referralDiscount => 50;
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
//           spreadRadius: 0,
//         ),
//       ],
//     ),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'With Free Corporate Membership, you will continue to use:',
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
//               _BenefitRow(text: 'Access To Clubs Within All Branch Office Localities'),
//               _BenefitRow(text: 'Check Club Ratings And Reviews'),
//               _BenefitRow(
//                 text: 'Employees Can Tag Company Followed By The Admin Approval',
//               ),
//               _BenefitRow(
//                 text:
//                     'Release Payments On Monthly Basis Directly By Office Finances Or Members Pays Directly Based On The Choice You Have Made At The Time Of Registration',
//               ),
//               _BenefitRow(
//                 text: 'Access To Coach For Training And Merchandisers For Promotions',
//               ),
//               _BenefitRow(text: 'Subscribe To The Events And Tournaments'),
//               _BenefitRow(
//                 text: 'Access To The Employees Welfare Utilization Dashboard',
//               ),
//               _BenefitRow(
//                 text: 'Track Financial Investments On The Health Welfare Program',
//               ),
//               _BenefitRow(text: 'Readable Access To The Forum Discussion'),
//             ],
//           ),
//         ),
//         const SizedBox(height: 22),
//         const Text(
//           'With Free Corporate Membership, you will lack the following (but get XX days trial for *)',
//           style: TextStyle(
//             fontSize: 14,
//             color: Colors.red,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         SizedBox(height: 14),
//         CorporateMobileMissingServicesList(),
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
//             return _buildServiceOption(
//               serviceKey,
//               service.name,
//               (service.description2?.isNotEmpty ?? false)
//                   ? service.description2!
//                   : (service.description1 ?? ''),
//               service.amountValue,
//               imageUrl: service.imageUrl,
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
// })
// {
//   final isSelected = _selectedServices[key] ?? false;
//
//   return InkWell(
//     onTap: () {
//       setState(() {
//         _selectedServices[key] = !isSelected;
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
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Icon
//           _buildServiceIconWidget(key, imageUrl),
//           const SizedBox(width: 12),
//           // Title and Description
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   title,
//                   style: const TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.w600,
//                     color: Color(0xFF1E293B),
//                   ),
//                 ),
//                 const SizedBox(height: 6),
//                 Text(
//                   description,
//                   style: const TextStyle(fontSize: 12, color: Colors.red, height: 1.4),
//                 ),
//               ],
//             ),
//           ),
//           const SizedBox(width: 12),
//           // Price Section
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//               const Text(
//                 'Monthly Fee',
//                 style: TextStyle(
//                   fontSize: 11,
//                   color: Colors.grey,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//               const SizedBox(height: 4),
//               Text(
//                 'USD ${price.toInt()}',
//                 style: const TextStyle(
//                   fontSize: 16,
//                   fontWeight: FontWeight.w700,
//                   color: Color(0xFF1E293B),
//                 ),
//               ),
//             ],
//           ),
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
//   if (normalizedKey.contains('coach_ratings') ||
//       normalizedKey.contains('coach ratings')) {
//     icon = Icons.star;
//     color = Colors.orange;
//   } else if (normalizedKey.contains('events') ||
//       normalizedKey.contains('tournaments')) {
//     icon = Icons.emoji_events;
//     color = Colors.amber;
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
//     padding: const EdgeInsets.all(6),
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
//                 setState(() => _isLoadingServices = true);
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
//                     // Save role to storage unconditionally to ensure it's up to date
//                     await _storageService.saveString('user_role', 'corporate');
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
//                       setState(() => _isLoadingServices = false);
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
//                     await _saveOptionalPaidServices();
//                   }
//                 } on ApiException catch (e) {
//                   if (mounted) {
//                     setState(() => _isLoadingServices = false);
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       SnackBar(content: Text(e.message), backgroundColor: Colors.red),
//                     );
//                   }
//                 } catch (e) {
//                   if (mounted) {
//                     setState(() => _isLoadingServices = false);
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

// class CorporateFreeMembershipBenefits extends StatelessWidget {
//   const CorporateFreeMembershipBenefits({super.key});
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
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'With Free Corporate Membership, you will continue to use:',
//             style: TextStyle(
//               fontSize: 16,
//               fontWeight: FontWeight.w600,
//               color: Colors.green,
//             ),
//           ),
//           const SizedBox(height: 18),
//           const Padding(
//             padding: EdgeInsets.only(left: 2.0),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 _BenefitRow(text: 'Access To Clubs Within All Branch Office Localities'),
//                 _BenefitRow(text: 'Check Club Ratings And Reviews'),
//                 _BenefitRow(
//                   text: 'Employees Can Tag Company Followed By The Admin Approval',
//                 ),
//                 _BenefitRow(
//                   text:
//                       'Release Payments On Monthly Basis Directly By Office Finances Or Members Pays Directly Based On The Choice You Have Made At The Time Of Registration',
//                 ),
//                 _BenefitRow(
//                   text: 'Access To Coach For Training And Merchandisers For Promotions',
//                 ),
//                 _BenefitRow(text: 'Subscribe To The Events And Tournaments'),
//                 _BenefitRow(
//                   text: 'Access To The Employees Welfare Utilization Dashboard',
//                 ),
//                 _BenefitRow(
//                   text: 'Track Financial Investments On The Health Welfare Program',
//                 ),
//                 _BenefitRow(text: 'Readable Access To The Forum Discussion'),
//               ],
//             ),
//           ),
//           const SizedBox(height: 22),
//           const Text(
//             'With Free Corporate Membership, you will lack the following (but get XX days trial for *)',
//             style: TextStyle(
//               fontSize: 14,
//               color: Colors.red,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           const SizedBox(height: 14),
//           const CorporateMobileMissingServicesList(),
//         ],
//       ),
//     );
//   }
// }

// class CorporateMobileMissingServicesList extends StatelessWidget {
//   const CorporateMobileMissingServicesList({super.key});
//   @override
//   Widget build(BuildContext context) {
//     final List<_MobileMissingService> missing = [
//       _MobileMissingService(
//         emoji: '⭐',
//         name: 'Unlock Coach Ratings',
//         description:
//             'You Will Be Able To Unlock Coach Ratings To Select Your Preferred Coach.',
//       ),
//       _MobileMissingService(
//         emoji: '🏆',
//         name: 'Scheduling Events & Tournaments & Avail Sponsorship',
//         description:
//             'You will be able to schedule events and tournaments, avail sponsorship’s if available and promote the same to all members, corporate, coaches and merchandisers.',
//         hasTrial: true,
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
//             'Various alerts like your Booking, Tournaments, etc can be received with the Business User Membership only.',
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
