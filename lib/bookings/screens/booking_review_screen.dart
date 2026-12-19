import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_strings.dart';
import '../../../role_specific/common/role_router.dart';
import '../../shared/widgets/role_sidebar_theme.dart';
import 'un_used_screens/team_definition_screen.dart';

class BookingReviewScreen extends StatefulWidget {
  final String selectedClub;
  final String selectedSport;
  final String selectedArea;
  final DateTime selectedDate;
  final RangeValues distanceRange;
  final UserRole? role;
  final String? selectedSlot;
  final String? selectedCourt;
  final String? selectedTime;

  const BookingReviewScreen({
    super.key,
    required this.selectedClub,
    required this.selectedSport,
    required this.selectedArea,
    required this.selectedDate,
    required this.distanceRange,
    this.role,
    this.selectedSlot,
    this.selectedCourt,
    this.selectedTime,
  });

  @override
  State<BookingReviewScreen> createState() => _BookingReviewScreenState();
}

class _BookingReviewScreenState extends State<BookingReviewScreen> {
  bool allowLocalCoaches = true;
  List<bool> selectedCoaches = [true, false, true];
  int coachesRequired = 4;
  int coachesRequested = 6;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          AppStrings.bookingReview,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: widget.role != null
            ? Colors.transparent
            : const Color(0xFF007BFF),
        flexibleSpace: widget.role != null
            ? Container(
                decoration: BoxDecoration(
                  gradient: RoleSidebarThemes.of(widget.role!).background,
                ),
              )
            : null,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selected Slots Section
            _buildSelectedSlotsSection(),
            const SizedBox(height: 20),

            // Select Coach Section
            _buildSelectCoachSection(),
            const SizedBox(height: 80), // Space for bottom buttons
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              spreadRadius: 1,
              blurRadius: 5,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.grey),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    AppStrings.cancel,
                    style: GoogleFonts.poppins(
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.grey),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    AppStrings.prev,
                    style: GoogleFonts.poppins(
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _handleSendRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF007BFF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    AppStrings.sendRequest,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedSlotsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.15),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.selectedSlots,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),

          // Wednesday, March 5, 2025
          _buildDateSection('Wednesday, March 5, 2025', [
            {'time': '10:30', 'status': AppStrings.available, 'color': Colors.green},
            {'time': '11:00', 'status': AppStrings.available, 'color': Colors.green},
            {'time': '11:00', 'status': AppStrings.rushing, 'color': Colors.orange},
          ]),
          const SizedBox(height: 16),

          // Friday, March 7, 2025
          _buildDateSection('Friday, March 7, 2025', [
            {'time': '10:30', 'status': AppStrings.available, 'color': Colors.green},
            {'time': '11:00', 'status': AppStrings.available, 'color': Colors.green},
            {'time': '11:00', 'status': AppStrings.available, 'color': Colors.green},
            {'time': '11:00', 'status': AppStrings.rushing, 'color': Colors.orange},
          ]),
        ],
      ),
    );
  }

  Widget _buildDateSection(String date, List<Map<String, dynamic>> slots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF007BFF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${AppStrings.usd} 10000 9800 ${AppStrings.twentyPercentOff}',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Court Label and Slots
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Court Label
            Container(
              width: 60,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '${AppStrings.courtLabel} 2',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ),
            // Slots
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: slots
                      .map(
                        (slot) =>
                            _buildSlotCard(slot['time'], slot['status'], slot['color']),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSlotCard(String time, String status, Color statusColor) {
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.1),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  time,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    status,
                    style: GoogleFonts.poppins(
                      fontSize: 8,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${AppStrings.usd} 5000',
                  style: GoogleFonts.poppins(
                    fontSize: 8,
                    decoration: TextDecoration.lineThrough,
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  '4900',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          // 20% Off Badge
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomRight: Radius.circular(4),
                ),
              ),
              child: Text(
                AppStrings.twentyPercentOff,
                style: GoogleFonts.poppins(
                  fontSize: 7,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectCoachSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.15),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.selectCoach,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),

          // Allow Local Coaches Checkbox
          Row(
            children: [
              Checkbox(
                value: allowLocalCoaches,
                onChanged: (value) {
                  setState(() {
                    allowLocalCoaches = value ?? false;
                  });
                },
                activeColor: const Color(0xFF007BFF),
              ),
              Expanded(
                child: Text(
                  AppStrings.allowLocalCoachesLabel,
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Coach Table
          _buildCoachTable(),
          const SizedBox(height: 16),

          // Coach Quantity Inputs
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.noOfCoachRequired,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: coachesRequired.toString(),
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        setState(() {
                          coachesRequired = int.tryParse(value) ?? 4;
                        });
                      },
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.noOfCoachRequested,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: coachesRequested.toString(),
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        setState(() {
                          coachesRequested = int.tryParse(value) ?? 6;
                        });
                      },
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCoachTable() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF007BFF),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTableHeader(AppStrings.action, 60),
                  _buildTableHeader(AppStrings.coach, 120),
                  _buildTableHeader(AppStrings.rating, 100),
                  _buildTableHeader(AppStrings.genderPreference, 120),
                  _buildTableHeader(AppStrings.specialisation, 150),
                  _buildTableHeader(AppStrings.coachingExperience, 150),
                  _buildTableHeader(AppStrings.certification, 150),
                  _buildTableHeader(AppStrings.languageSpoken, 120),
                  _buildTableHeader(AppStrings.availability, 150),
                  _buildTableHeader(AppStrings.distance, 120),
                  _buildTableHeader(AppStrings.hourlySessionRate, 120),
                ],
              ),
            ),
          ),
          // Coach Rows
          ...List.generate(3, (index) => _buildCoachRow(index)),
        ],
      ),
    );
  }

  Widget _buildTableHeader(String text, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildCoachRow(int index) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Action
            SizedBox(
              width: 60,
              child: Checkbox(
                value: selectedCoaches[index],
                onChanged: (value) {
                  setState(() {
                    selectedCoaches[index] = value ?? false;
                  });
                },
                activeColor: const Color(0xFF007BFF),
              ),
            ),
            // Coach
            SizedBox(
              width: 120,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.grey.shade300,
                    child: Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Riya Mehra',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Rating
            SizedBox(
              width: 100,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '4.8',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 4),
                      ...List.generate(
                        5,
                        (i) => Icon(Icons.star, size: 12, color: Colors.amber),
                      ),
                    ],
                  ),
                  Text(
                    '36 ${AppStrings.reviews}',
                    style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            // Gender Preference
            SizedBox(
              width: 120,
              child: Text(
                'Male, Female, Other',
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.black87),
              ),
            ),
            // Specialisation
            SizedBox(
              width: 150,
              child: Text(
                'Football (U17), Tennis, Strength & Conditioning',
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.black87),
              ),
            ),
            // Coaching Experience
            SizedBox(
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '5+ Years',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    'Former National Player',
                    style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            // Certification
            SizedBox(
              width: 150,
              child: Text(
                'AIFF D-License, NASM CPT, First-Aid Certified',
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.black87),
              ),
            ),
            // Language Spoken
            SizedBox(
              width: 120,
              child: Text(
                AppStrings.english,
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.black87),
              ),
            ),
            // Availability
            SizedBox(
              width: 150,
              child: Text(
                'Weekdays 6-9 PM, Weekends Full Day',
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.black87),
              ),
            ),
            // Distance
            SizedBox(
              width: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '5 ${AppStrings.milesFromVenue}',
                    style: GoogleFonts.poppins(fontSize: 10, color: Colors.black87),
                  ),
                  Text(
                    'Richardson 62226',
                    style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            // Hourly/Session Rate
            SizedBox(
              width: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppStrings.usd} 50',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    AppStrings.moreOptions,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: const Color(0xFF007BFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSendRequest() {
    final selectedCount = selectedCoaches.where((selected) => selected).length;

    if (selectedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.pleaseSelectOneCoach, style: GoogleFonts.poppins()),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.coachSelectionCompleted, style: GoogleFonts.poppins()),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    // Navigate to team definition screen
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TeamDefinitionScreen(
          selectedClub: widget.selectedClub,
          selectedSport: widget.selectedSport,
          selectedArea: widget.selectedArea,
          selectedDate: widget.selectedDate,
          distanceRange: widget.distanceRange,
          role: widget.role,
        ),
      ),
    );
  }
}
