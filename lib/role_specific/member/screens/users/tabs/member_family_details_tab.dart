import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:smart_sports/core/providers/profile_members_provider.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/map_widget.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';

/// Member role-specific Family Details tab (Read-Only / View-Only mode).
/// Displays family member details, custom black-pill UI structure,
/// interactive Radius Map visualization, and custom circular club markers.
class MemberFamilyDetailsTab extends ConsumerStatefulWidget {
  final int userId;
  final UserRole role;

  const MemberFamilyDetailsTab({
    super.key,
    required this.userId,
    this.role = UserRole.member,
  });

  @override
  ConsumerState<MemberFamilyDetailsTab> createState() => _MemberFamilyDetailsTabState();
}

class _MemberFamilyDetailsTabState extends ConsumerState<MemberFamilyDetailsTab> {
  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(profileMembersByIdProvider(widget.userId));
    final theme = RoleSidebarThemes.of(widget.role);
    final accentColor = theme.background.colors.last;

    return asyncData.when(
      loading: () => const BranchesTabShimmer(),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44, color: Colors.red),
              const SizedBox(height: 12),
              const Text('Failed to load family member details'),
              const SizedBox(height: 8),
              Text(
                e.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  ref.invalidate(profileMembersByIdProvider(widget.userId));
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (data) {
        final noOfMembers = (data['no_of_members'] is int)
            ? data['no_of_members'] as int
            : 0;
        final membersRaw = (data['members'] is List)
            ? List<Map<String, dynamic>>.from(
                (data['members'] as List).whereType<Map>().map(
                  (m) => Map<String, dynamic>.from(m),
                ),
              )
            : <Map<String, dynamic>>[];

        return MemberFamilyDetailsContent(
          userId: widget.userId,
          role: widget.role,
          accentColor: accentColor,
          initialMembers: membersRaw,
          noOfMembers: noOfMembers,
        );
      },
    );
  }
}

class MemberFamilyDetailsContent extends StatefulWidget {
  final int userId;
  final UserRole role;
  final Color accentColor;
  final List<Map<String, dynamic>> initialMembers;
  final int noOfMembers;

  const MemberFamilyDetailsContent({
    super.key,
    required this.userId,
    required this.role,
    required this.accentColor,
    required this.initialMembers,
    required this.noOfMembers,
  });

  @override
  State<MemberFamilyDetailsContent> createState() => _MemberFamilyDetailsContentState();
}

class _MemberFamilyDetailsContentState extends State<MemberFamilyDetailsContent> {
  late List<Map<String, dynamic>> _members;

  @override
  void initState() {
    super.initState();
    _members = List.from(widget.initialMembers);
  }

  Map<String, dynamic> _defaultMember(int index) => {
        'id': index,
        'isHead': index == 0,
        'firstName': '',
        'lastName': '',
        'email': '',
        'dateOfBirth': null,
        'gender': 'Select',
        'contactNumber': '',
        'countryCode': '+91',
        'membershipType': 'Select',
        'sportsInterested': <String>[],
        'skillLevel': null,
        'languageSpoken': null,
        'medicalNotes': '',
        'addressSameAsSignUp': true,
        'practicePlanSameAsMain': true,
        'preferredClubsSameAsMain': true,
        'address': {
          'line1': '',
          'line2': '',
          'city': '',
          'state': '',
          'zipCode': '',
          'country': '',
        },
        'practicePlans': <Map<String, dynamic>>[],
        'preferredClubs': <String>[],
        'distance': 5.0,
      };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Number of Family Members Header Card
          _buildOutlinedFieldBox(
            label: 'Number Of Family Members',
            child: Text(
              '${widget.noOfMembers}',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Member Details Cards List
          ...List.generate(_members.length, (index) {
            final member = _members[index];
            final isHead = index == 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _MemberFamilyCardItem(
                member: member,
                index: index,
                isHead: isHead,
                accentColor: widget.accentColor,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOutlinedFieldBox({required String label, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 2),
          DefaultTextStyle(
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1F2937),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _MemberFamilyCardItem extends StatefulWidget {
  final Map<String, dynamic> member;
  final int index;
  final bool isHead;
  final Color accentColor;

  const _MemberFamilyCardItem({
    required this.member,
    required this.index,
    required this.isHead,
    required this.accentColor,
  });

  @override
  State<_MemberFamilyCardItem> createState() => _MemberFamilyCardItemState();
}

class _MemberFamilyCardItemState extends State<_MemberFamilyCardItem> {
  late bool _addressSame;
  late bool _practiceSame;
  late bool _preferredSame;
  late double _distance;
  late List<String> _sports;
  late List<String> _clubs;
  final List<Marker> _clubMarkers = [];

  // Default LatLng for Google Map center visualization
  final LatLng _mapCenter = const LatLng(21.1458, 79.0882);

  @override
  void initState() {
    super.initState();
    _addressSame = widget.member['addressSameAsSignUp'] == true ||
        widget.member['is_address_is_same_as_user'] == 1;
    _practiceSame = widget.member['practicePlanSameAsMain'] == true ||
        widget.member['is_practice_plan_same_main_member'] == 1;
    _preferredSame = widget.member['preferredClubsSameAsMain'] == true ||
        widget.member['is_preferred_clubs_same_main_member'] == 1;

    _distance = (widget.member['distance'] is num)
        ? (widget.member['distance'] as num).toDouble()
        : 5.0;

    final sportsRaw = widget.member['sportsInterested'] ?? widget.member['sports_interested_in'];
    _sports = _parseSportsHelper(sportsRaw);

    final clubsRaw = widget.member['preferredClubs'] ?? widget.member['prefer_clubs'];
    _clubs = (clubsRaw is List)
        ? clubsRaw.map((e) => (e is Map ? (e['club_name'] ?? e.toString()) : e.toString())).toList().cast<String>()
        : <String>[];

    _loadClubMarkers();
  }

  List<String> _parseSportsHelper(dynamic raw) {
    if (raw == null) return <String>[];
    final list = <String>[];
    if (raw is List) {
      for (final item in raw) {
        list.addAll(_cleanSportItem(item.toString()));
      }
    } else {
      list.addAll(_cleanSportItem(raw.toString()));
    }
    return list;
  }

  List<String> _cleanSportItem(String text) {
    var cleaned = text.trim();
    while (cleaned.startsWith('[') || cleaned.startsWith('"') || cleaned.startsWith("'")) {
      cleaned = cleaned.substring(1).trim();
    }
    while (cleaned.endsWith(']') || cleaned.endsWith('"') || cleaned.endsWith("'")) {
      cleaned = cleaned.substring(0, cleaned.length - 1).trim();
    }
    final list = <String>[];
    for (var part in cleaned.split(',')) {
      var item = part.trim();
      while (item.startsWith('[') || item.startsWith('"') || item.startsWith("'")) {
        item = item.substring(1).trim();
      }
      while (item.endsWith(']') || item.endsWith('"') || item.endsWith("'")) {
        item = item.substring(0, item.length - 1).trim();
      }
      if (item.isNotEmpty) list.add(item);
    }
    return list;
  }

  void _loadClubMarkers() async {
    final List<Color> colors = [
      const Color(0xFF414384),
      const Color(0xFF009A69),
      Colors.deepOrange,
      Colors.purple,
    ];

    final clubsRaw = widget.member['preferredClubs'] ?? widget.member['prefer_clubs'];
    List<Map<String, dynamic>> clubObjects = [];

    if (clubsRaw is List) {
      for (int i = 0; i < clubsRaw.length; i++) {
        final item = clubsRaw[i];
        if (item is Map) {
          final name = (item['club_name'] ?? item['name'] ?? 'Club').toString();
          final lat = (item['latitude'] is num)
              ? (item['latitude'] as num).toDouble()
              : (_mapCenter.latitude + (i == 0 ? 0.015 : -0.012));
          final lng = (item['longitude'] is num)
              ? (item['longitude'] as num).toDouble()
              : (_mapCenter.longitude + (i == 0 ? 0.015 : 0.018));
          clubObjects.add({'name': name, 'lat': lat, 'lng': lng});
        } else {
          final name = item.toString();
          final lat = _mapCenter.latitude + (i == 0 ? 0.015 : (i == 1 ? -0.012 : 0.010));
          final lng = _mapCenter.longitude + (i == 0 ? 0.015 : (i == 1 ? 0.018 : -0.014));
          clubObjects.add({'name': name, 'lat': lat, 'lng': lng});
        }
      }
    }

    List<Marker> markers = [];
    for (int i = 0; i < clubObjects.length; i++) {
      final club = clubObjects[i];
      final color = colors[i % colors.length];
      final icon = await _createCircleMarker(club['name'], color: color);
      markers.add(
        Marker(
          markerId: MarkerId('club_marker_$i'),
          position: LatLng(club['lat'], club['lng']),
          icon: icon,
          infoWindow: InfoWindow(title: club['name']),
        ),
      );
    }

    if (mounted) {
      setState(() {
        _clubMarkers.clear();
        _clubMarkers.addAll(markers);
      });
    }
  }

  Future<BitmapDescriptor> _createCircleMarker(
    String text, {
    Color color = const Color(0xFF232534),
  }) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    const double size = 44.0;
    const double radius = size / 2;

    // Background circle shadow
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawCircle(const Offset(radius, radius + 1), radius - 1, shadowPaint);

    // Background circle fill
    final Paint paint = Paint()..color = color;
    canvas.drawCircle(const Offset(radius, radius), radius - 2, paint);

    // White border
    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(const Offset(radius, radius), radius - 2, borderPaint);

    // Capital first letter text
    final String letter = text.isNotEmpty ? text[0].toUpperCase() : 'C';
    final TextPainter textPainter = TextPainter(textDirection: TextDirection.ltr);
    textPainter.text = TextSpan(
      text: letter,
      style: GoogleFonts.poppins(
        fontSize: 18.0,
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(radius - textPainter.width / 2, radius - textPainter.height / 2),
    );

    final image = await pictureRecorder.endRecording().toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return BitmapDescriptor.defaultMarker;
    return BitmapDescriptor.bytes(data.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isHead
        ? 'Member 1 Details (Head)'
        : 'Member ${widget.index + 1} Details';

    final firstNameVal = (widget.member['firstname'] ?? widget.member['firstName'] ?? '').toString();
    final lastNameVal = (widget.member['lastname'] ?? widget.member['lastName'] ?? '').toString();
    final emailVal = (widget.member['email'] ?? '').toString();
    final dobVal = (widget.member['dob'] ?? widget.member['dateOfBirth'] ?? '').toString();
    final genderVal = (widget.member['gender'] ?? '').toString();
    final phoneVal = (widget.member['mobile_phone'] ?? widget.member['contactNumber'] ?? '').toString();
    final phoneExtVal = (widget.member['mobile_phone_ext'] ?? widget.member['countryCode'] ?? '+91').toString();
    final membershipVal = (widget.member['membership_type'] ?? widget.member['membershipType'] ?? '').toString();
    final skillLevelRaw = (widget.member['skill_level'] ?? widget.member['skillLevel'] ?? widget.member['skill_level_id'] ?? '').toString();
    final skillLevelVal = skillLevelRaw.toLowerCase() == 'null' ? '' : skillLevelRaw;
    final languageRaw = (widget.member['language_spoken'] ?? widget.member['languageSpoken'] ?? '').toString();
    final languageVal = languageRaw.toLowerCase() == 'null' ? '' : languageRaw;
    final medicalNotesRaw = (widget.member['medical_notes'] ?? widget.member['medicalNotes'] ?? '').toString();
    final medicalNotesVal = medicalNotesRaw.toLowerCase() == 'null' ? '' : medicalNotesRaw;

    // Map markers: Residence pin + Custom circular club markers (with capitalized first letter)
    final Set<Marker> allMarkers = {
      Marker(
        markerId: const MarkerId('user_location'),
        position: _mapCenter,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Residence'),
      ),
      ..._clubMarkers,
    };

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1),
        gradient: AppTheme.userCardGradient,
        boxShadow: [AppTheme.userCardShadow],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Dark Navy Pill Header Badge
          Positioned(
            left: 8,
            top: -14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2B37),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(8, 26, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // First Name & Last Name (Responsive Row)
                _buildResponsiveFieldRow(
                  context,
                  _buildOutlinedBox(
                    label: 'First Name',
                    value: firstNameVal,
                  ),
                  _buildOutlinedBox(
                    label: 'Last Name',
                    value: lastNameVal,
                  ),
                ),
                const SizedBox(height: 16),

                // Email Address
                _buildOutlinedBox(
                  label: 'Email Address',
                  value: emailVal,
                ),
                const SizedBox(height: 16),

                // Date Of Birth & Gender (Responsive Row)
                _buildResponsiveFieldRow(
                  context,
                  _buildOutlinedBox(
                    label: 'Date Of Birth',
                    value: dobVal.isNotEmpty ? dobVal.split('T').first : '',
                    trailingIcon: Icons.calendar_today_outlined,
                  ),
                  _buildOutlinedBox(
                    label: 'Gender',
                    value: genderVal.isNotEmpty && genderVal != 'Select' ? genderVal : 'Male',
                    trailingIcon: Icons.arrow_drop_down,
                  ),
                ),
                const SizedBox(height: 16),

                // Contact Number & Membership Type (Responsive Row)
                _buildResponsiveFieldRow(
                  context,
                  _buildOutlinedBox(
                    label: 'Contact Number',
                    value: phoneVal.isNotEmpty ? '+$phoneExtVal $phoneVal' : '',
                  ),
                  _buildOutlinedBox(
                    label: 'Membership Type',
                    value: membershipVal.isNotEmpty && membershipVal != 'Select' ? membershipVal : 'Adult (18 And Above)',
                    trailingIcon: Icons.arrow_drop_down,
                  ),
                ),
                const SizedBox(height: 16),

                // Sports Interested In (View-Only Chips)
                _buildOutlinedBoxWithChips(
                  label: 'Sports Interested In',
                  chips: _sports,
                  isReadOnly: true,
                ),
                const SizedBox(height: 16),

                // Skill Level & Language Spoken (Responsive Row)
                _buildResponsiveFieldRow(
                  context,
                  _buildOutlinedBox(
                    label: 'Skill Level',
                    value: skillLevelVal.isNotEmpty ? skillLevelVal : 'Not specified',
                    trailingIcon: Icons.arrow_drop_down,
                  ),
                  _buildOutlinedBox(
                    label: 'Language Spoken',
                    value: languageVal.isNotEmpty ? languageVal : 'Not specified',
                    trailingIcon: Icons.arrow_drop_down,
                  ),
                ),
                const SizedBox(height: 16),

                // Medical Notes
                _buildOutlinedBox(
                  label: 'Medical Notes',
                  value: medicalNotesVal.isNotEmpty ? medicalNotesVal : 'None',
                ),
                const SizedBox(height: 16),

                // View-Only Checkbox: Address Is Same As Sign Up Address
                _buildCheckboxRow(
                  label: 'Address Is Same As Sign Up Address',
                  value: _addressSame,
                  isReadOnly: true,
                ),

                // Address Nested Card (If unchecked in target profile)
                if (!_addressSame) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Address',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildOutlinedBox(label: 'Address 1', value: ''),
                        const SizedBox(height: 16),
                        _buildOutlinedBox(label: 'Address 2', value: ''),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedBox(label: 'City', value: '', trailingIcon: Icons.arrow_drop_down),
                          _buildOutlinedBox(label: 'State', value: '', trailingIcon: Icons.arrow_drop_down),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedBox(label: 'Zip Code', value: ''),
                          _buildOutlinedBox(label: 'Country', value: '', trailingIcon: Icons.arrow_drop_down),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // View-Only Checkbox: Practice Plan Same As Main Member
                _buildCheckboxRow(
                  label: 'Practice Plan Same As Main Member',
                  value: _practiceSame,
                  isReadOnly: true,
                ),

                // Practice Plan Nested Card (If unchecked in target profile)
                if (!_practiceSame) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Practice Plan',
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        _buildPracticePlanItem(planNum: 1, days: '', time: ''),
                        const SizedBox(height: 12),
                        _buildPracticePlanItem(planNum: 2, days: '', time: ''),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // View-Only Checkbox: Preferred Clubs Are Same As Main Member
                _buildCheckboxRow(
                  label: 'Preferred Clubs Are Same As Main Member',
                  value: _preferredSame,
                  isReadOnly: true,
                ),

                // Preferred Club Nested Card (If unchecked in target profile)
                if (!_preferredSame) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Preferred Club',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildOutlinedBoxWithChips(
                          label: 'Select Clubs',
                          chips: _clubs,
                          isReadOnly: true,
                        ),
                        const SizedBox(height: 16),

                        // Distance Box
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.lightBlue.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Distance',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 36,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.grey.shade400),
                                ),
                                child: Text(
                                  '${_distance.toInt()}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '(Preferred Radius Distance)',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.red.shade700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.lightBlue.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Km',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Interactive Google Map View with Red Radius Circle and Club Markers
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 230,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: MapWidget(
                              latitude: _mapCenter.latitude,
                              longitude: _mapCenter.longitude,
                              zoom: 12.5,
                              showMyLocationButton: false,
                              enableZoomControls: true,
                              markers: allMarkers.toList(),
                              circles: {
                                Circle(
                                  circleId: const CircleId('preferred_radius_circle'),
                                  center: _mapCenter,
                                  radius: _distance * 1000,
                                  fillColor: Colors.red.withValues(alpha: 0.12),
                                  strokeColor: Colors.red,
                                  strokeWidth: 2,
                                ),
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveFieldRow(BuildContext context, Widget child1, Widget child2) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return Column(
        children: [
          child1,
          const SizedBox(height: 16),
          child2,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: child1),
        const SizedBox(width: 12),
        Expanded(child: child2),
      ],
    );
  }

  Widget _buildOutlinedBox({
    required String label,
    required String value,
    IconData? trailingIcon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                ),
              ),
              if (trailingIcon != null)
                Icon(trailingIcon, size: 18, color: const Color(0xFF1E2B37)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOutlinedBoxWithChips({
    required String label,
    required List<String> chips,
    bool isReadOnly = true,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: chips.map((chip) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E2B37),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        chip,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Icon(Icons.arrow_drop_down, color: const Color(0xFF1E2B37), size: 20),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCheckboxRow({
    required String label,
    required bool value,
    bool isReadOnly = true,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: value,
            onChanged: isReadOnly ? null : (_) {},
            activeColor: const Color(0xFF1E2B37),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E2B37),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNestedCard({
    required String pillTitle,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBED4E3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 14,
            top: -13,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2B37),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                pillTitle,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildPracticePlanItem({
    required int planNum,
    required String days,
    required String time,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2B37),
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            'Plan $planNum',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildOutlinedBox(label: 'Practice Days', value: days, trailingIcon: Icons.arrow_drop_down),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildOutlinedBox(label: 'Practice Time', value: time),
        ),
      ],
    );
  }
}
