import 'package:flutter/material.dart';
import 'package:smart_sports/bookings/screens/booking_management_screen.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

class FreelancerBookingsPage extends StatelessWidget {
  const FreelancerBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const BookingManagementScreen(
      role: UserRole.freelancer,
      selectedIndex: 4, // Bookings is at index 3 (courts removed)
    );
  }
}
