import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

class SlotAmountModel {
  final int? courtId;
  final num? perSlotAmt;
  final int? noSlots;
  final num? totalAmt;

  const SlotAmountModel({
    this.courtId,
    this.perSlotAmt,
    this.noSlots,
    this.totalAmt,
  });
}

class SelectedSlotsScreen extends ConsumerStatefulWidget {
  final UserRole? role;
  final List<SlotAmountModel> availableSlots;
  final List<SlotAmountModel> waitingSlots;
  final Map<int, String> courtNames;

  const SelectedSlotsScreen({
    super.key,
    required this.role,
    required this.availableSlots,
    required this.waitingSlots,
    required this.courtNames,
  });

  @override
  ConsumerState<SelectedSlotsScreen> createState() =>
      _SelectedSlotsScreenState();
}

class _SelectedSlotsScreenState extends ConsumerState<SelectedSlotsScreen> {
  bool allowLocalCoaches = true;
  final TextEditingController coachRequiredController = TextEditingController(
    text: '1',
  );
  final TextEditingController coachRequestedController = TextEditingController(
    text: '1',
  );

  // Track selected coaches
  final Set<int> selectedCoachIds = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          'Selected Slots',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.all(14.w),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSelectedSlotsCard(),
                        SizedBox(height: 16.h),
                        _buildSelectCoachSection(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFF8F9FA),
            child: _buildBookingStepBar(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingStepBar(BuildContext context) {
    return BookingStepBar(
      role: widget.role,
      isNextActive: true,
      onCancel: () => Navigator.of(context).pop(),
      onPrevious: () => Navigator.of(context).pop(),
      onNext: () {
        // Next step navigation to Review Screen
      },
      showPrevious: true,
    );
  }

  Widget _buildSelectedSlotsCard() {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selected Slots',
            style: GoogleFonts.poppins(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF343A40),
            ),
          ),
          SizedBox(height: 16.h),
          if (widget.availableSlots.isNotEmpty) ...[
            _buildSlotSubSection(
              'AVAILABLE SLOTS',
              const Color(0xFF28A745),
              widget.availableSlots,
            ),
            if (widget.waitingSlots.isNotEmpty) SizedBox(height: 24.h),
          ],
          if (widget.waitingSlots.isNotEmpty) ...[
            _buildSlotSubSection(
              'WAITING SLOTS',
              const Color(0xFFDC3545),
              widget.waitingSlots,
              subLabel: '(Not Charged Until Confirmed)',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlotSubSection(
    String label,
    Color labelColor,
    List<SlotAmountModel> slots, {
    String? subLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: labelColor,
              ),
            ),
            if (subLabel != null) ...[
              SizedBox(width: 8.w),
              Text(
                subLabel,
                style: GoogleFonts.poppins(fontSize: 8.sp, color: Colors.grey),
              ),
            ],
          ],
        ),
        SizedBox(height: 12.h),
        ...slots.map((slot) {
          final courtId = slot.courtId;
          final courtName =
              (courtId != null ? widget.courtNames[courtId] : null) ??
              'Court ${courtId ?? '-'}';
          return Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    courtName,
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF007BFF),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                Text(
                  '${slot.perSlotAmt ?? 0} USD/Slot',
                  style: GoogleFonts.poppins(
                    fontSize: 9.sp,
                    color: Colors.grey.shade700,
                  ),
                ),
                SizedBox(width: 4.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    '${slot.noSlots ?? 0}',
                    style: GoogleFonts.poppins(fontSize: 9.sp),
                  ),
                ),
                SizedBox(width: 4.w),
                Text(
                  'Slots',
                  style: GoogleFonts.poppins(
                    fontSize: 9.sp,
                    color: Colors.grey.shade700,
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  'USD ${slot.totalAmt ?? 0}',
                  style: GoogleFonts.poppins(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSelectCoachSection() {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Coach',
            style: GoogleFonts.poppins(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF343A40),
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: _buildInputField(
                  'No Of Coaches Required',
                  coachRequiredController,
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: _buildInputField(
                  'No Of Coach Requested',
                  coachRequestedController,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              SizedBox(
                width: 20.w,
                height: 20.w,
                child: Checkbox(
                  value: allowLocalCoaches,
                  onChanged: (val) =>
                      setState(() => allowLocalCoaches = val ?? false),
                  activeColor: const Color(0xFF007BFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Allow Local Coaches To Apply For The Coaching Role In This Event.',
                  style: GoogleFonts.poppins(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF343A40),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 24.h),
          // ListView.separated(
          //   shrinkWrap: true,
          //   physics: const NeverScrollableScrollPhysics(),
          //   itemCount: 3,
          //   separatorBuilder: (context, index) => SizedBox(height: 16.h),
          //   itemBuilder: (context, index) => _buildCoachCard(index),
          // ),
        ],
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 8.h),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12.w,
              vertical: 8.h,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.r),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          style: GoogleFonts.poppins(fontSize: 12.sp),
        ),
      ],
    );
  }

  Widget _buildCoachCard(int index) {
    final bool isSelected = selectedCoachIds.contains(index);

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isSelected ? const Color(0xFF007BFF) : Colors.grey.shade200,
          width: isSelected ? 1.5.w : 1.w,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 20.w,
                height: 20.w,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        selectedCoachIds.add(index);
                      } else {
                        selectedCoachIds.remove(index);
                      }
                    });
                  },
                  activeColor: const Color(0xFF007BFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              CircleAvatar(
                radius: 24.r,
                backgroundColor: Colors.grey.shade300,
                backgroundImage: const NetworkImage(
                  'https://via.placeholder.com/150',
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riya Mehra',
                      style: GoogleFonts.poppins(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF007BFF),
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          '4.8',
                          style: GoogleFonts.poppins(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        ...List.generate(5, (starIndex) {
                          const double ratingVal = 4.8;
                          if (ratingVal >= starIndex + 1) {
                            return Icon(
                              Icons.star,
                              size: 14.sp,
                              color: Colors.amber,
                            );
                          } else if (ratingVal > starIndex) {
                            return Icon(
                              Icons.star_half,
                              size: 14.sp,
                              color: Colors.amber,
                            );
                          } else {
                            return Icon(
                              Icons.star_border,
                              size: 14.sp,
                              color: Colors.amber,
                            );
                          }
                        }),
                        SizedBox(width: 4.w),
                        Text(
                          '',
                          style: GoogleFonts.poppins(
                            fontSize: 10.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'USD 50',
                    style: GoogleFonts.poppins(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'More Options',
                    style: GoogleFonts.poppins(
                      fontSize: 9.sp,
                      color: Colors.grey.shade600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildInfoRow(
            'Specialisation',
            'Football (U17), Tennis, Strength & Conditioning',
          ),
          _buildInfoRow(
            'Coaching Experience',
            '5+ Years (Former National Player)',
          ),
          _buildInfoRow(
            'Certification',
            'AIFF D-License, NASM CPT, First-Aid Certified',
          ),
          _buildInfoRow('Language Spoken', 'English'),
          _buildInfoRow('Availability', 'Weekdays 6-9 PM, Weekends Full Day'),
          _buildInfoRow(
            'Distance',
            '5 Miles From Event Venue (Richardson 52226)',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130.w,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11.sp,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
