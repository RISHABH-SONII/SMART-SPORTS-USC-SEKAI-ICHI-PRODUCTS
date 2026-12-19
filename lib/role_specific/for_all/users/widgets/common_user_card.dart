import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_model.dart';

class CommonUserCard extends StatelessWidget {
  final CommonUserModel user;
  final Gradient gradient;
  final Color accentColor;
  final VoidCallback? onDelete;
  final VoidCallback? onView;
  final bool showVerifiedBadge;

  const CommonUserCard({
    super.key,
    required this.user,
    required this.gradient,
    required this.accentColor,
    this.onDelete,
    this.onView,
    this.showVerifiedBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEAF1F8), Color(0xFF9FBFD8)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onView,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
            child: Column(
              children: [
                _buildInfoRow('User Name', user.username ?? 'Unknown', showBadge: showVerifiedBadge),
                const SizedBox(height: 10),
                _buildInfoRow('Company Name', user.companyName ?? 'N/A'),
                const SizedBox(height: 10),
                _buildInfoRow('Department', user.department ?? 'N/A'),
                const SizedBox(height: 10),
                _buildInfoRow('Designation', user.designation ?? 'N/A'),
                const SizedBox(height: 10),
                _buildInfoRow('Role', user.userRole ?? 'N/A'),
                const SizedBox(height: 10),
                _buildInfoRow('Mobile', user.mobileNumber ?? 'N/A'),
                const SizedBox(height: 10),
                _buildInfoRow('Email', user.email ?? 'N/A'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool showBadge = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF2B364B),
                fontWeight: FontWeight.w700,
                fontFamily: 'Montserrat',
              ),
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF333333),
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Poppins',
                      height: 1.0,
                    ),
                  ),
                ),
                if (showBadge) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified, color: Colors.blue, size: 16),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
