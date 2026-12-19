import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_subscription_model.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

class PaymentDetailsCard extends ConsumerWidget {
  final String? paymentMethod;
  final String? paymentStatus;
  final String? startDate;
  final String? endDate;
  final String? paymentDate;
  final String? paymentTime;
  final List<SubscriptionItemModel>? items;
  final String? dateFormat;

  const PaymentDetailsCard({
    super.key,
    this.paymentMethod,
    this.paymentStatus,
    this.startDate,
    this.endDate,
    this.paymentDate,
    this.paymentTime,
    this.items,
    this.dateFormat,
  });

  String _formatDisplayDate(WidgetRef ref, String raw) {
    if (raw == '-' || raw.trim().isEmpty) return '-';
    final parsed = AppDateUtils.parseDate(raw) ?? DateTime.tryParse(raw);
    if (parsed == null) return raw;
    if (dateFormat != null && dateFormat!.trim().isNotEmpty) {
      return AppDateUtils.formatDate(parsed, dateFormat);
    }
    return AppDateUtils.formatGlobalDate(ref, parsed);
  }

  String _formatDisplayTime(String raw) {
    if (raw == '-' || raw.trim().isEmpty) return '-';
    try {
      final trimmed = raw.trim();
      if (trimmed.contains('T') || trimmed.contains(' ')) {
        final parsed = DateTime.tryParse(trimmed);
        if (parsed != null) {
          return DateFormat('HH:mm:ss').format(parsed);
        }
        final parts = trimmed.split(RegExp(r'[ T]'));
        if (parts.length > 1 && parts[1].isNotEmpty) {
          return parts[1];
        }
      }
      return trimmed;
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    // Extract details from first paid item if available
    String method = paymentMethod ?? '';
    String status = paymentStatus ?? '';
    String start = startDate ?? '';
    String end = endDate ?? '';
    String pDate = paymentDate ?? '';
    String pTime = paymentTime ?? '';

    bool hasPaidItem = items != null && items!.any((i) => i.isPaid);
    if (items != null && items!.isNotEmpty) {
      for (final item in items!) {
        if (hasPaidItem ? item.isPaid : true) {
          method = method.isEmpty ? (item.paymentMethod ?? '') : method;
          status = status.isEmpty ? (item.paymentStatus ?? '') : status;
          start = start.isEmpty
              ? (item.startDate ?? item.paymentDate ?? item.createdAt ?? '')
              : start;
          end = end.isEmpty ? (item.endDate ?? '') : end;
          pDate = pDate.isEmpty
              ? (item.paymentDate ?? item.startDate ?? item.createdAt ?? '')
              : pDate;
          pTime = pTime.isEmpty
              ? (item.paymentTime ?? item.createdAt ?? '')
              : pTime;
          break;
        }
      }
    }

    if (method.trim().isEmpty) method = '-';
    if (status.trim().isEmpty) status = '-';
    if (start.trim().isEmpty) start = '-';
    if (end.trim().isEmpty) end = '-';
    if (pDate.trim().isEmpty) pDate = '-';
    if (pTime.trim().isEmpty) pTime = '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Details',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: EdgeInsets.all(isMobile ? 10 : 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildDetailRowBar(
                title: 'Payment Method:',
                value: method,
                isPill: false,
                isMobile: isMobile,
              ),
              const SizedBox(height: 8),
              _buildDetailRowBar(
                title: 'Payment Status:',
                value: status,
                isPill: false,
                isMobile: isMobile,
              ),
              const SizedBox(height: 8),
              _buildDetailRowBar(
                title: 'Subscription Start Date:',
                value: _formatDisplayDate(ref, start),
                isPill: true,
                isMobile: isMobile,
              ),
              const SizedBox(height: 8),
              _buildDetailRowBar(
                title: 'Subscription End Date:',
                value: _formatDisplayDate(ref, end),
                isPill: true,
                isMobile: isMobile,
              ),
              const SizedBox(height: 8),
              _buildDetailRowBar(
                title: 'Payment Date:',
                value: _formatDisplayDate(ref, pDate),
                isPill: true,
                isMobile: isMobile,
              ),
              const SizedBox(height: 8),
              _buildDetailRowBar(
                title: 'Payment Time',
                value: _formatDisplayTime(pTime),
                isPill: true,
                isMobile: isMobile,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRowBar({
    required String title,
    required String value,
    required bool isPill,
    bool isMobile = false,
  }) {
    final rightWidth = isMobile ? 105.0 : 125.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 10 : 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: isMobile ? 11.5 : 13,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(width: 8),
          isPill
              ? Container(
                  constraints: BoxConstraints(
                    minWidth: rightWidth,
                    maxWidth: isMobile ? 165.0 : 190.0,
                  ),
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6E8F6).withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.8),
                      width: 1,
                    ),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Text(
                      value,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: GoogleFonts.poppins(
                        fontSize: isMobile ? 11.5 : 12.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                )
              : Container(
                  width: rightWidth,
                  height: 30,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    value.toUpperCase(),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: isMobile ? 12.5 : 13.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
