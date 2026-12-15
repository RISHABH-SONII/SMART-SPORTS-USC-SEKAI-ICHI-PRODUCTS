import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/club/screens/transactions/models/transaction_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

class CommonTransactionCard extends ConsumerWidget {
  final TransactionModel transaction;
  final UserRole role;
  final String period; // 'ALL', 'Financial Year', 'Flexible Duration'
  final VoidCallback? onDownloadReceipt;
  final VoidCallback? onShowInvoice;

  final String? paymentType;

  const CommonTransactionCard({
    super.key,
    required this.transaction,
    required this.role,
    this.period = 'ALL',
    this.paymentType,
    this.onDownloadReceipt,
    this.onShowInvoice,
  });

  String _formatDate(WidgetRef ref, String dateStr) {
    if (dateStr.trim().isEmpty) return '-';
    try {
      final date = AppDateUtils.parseDate(dateStr.trim()) ??
          DateTime.tryParse(dateStr.trim());
      if (date != null) {
        return AppDateUtils.formatGlobalDate(ref, date);
      }
      return dateStr;
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String displayAmount = transaction.amount ??
        (transaction.netTotalAmount?.isNotEmpty == true
            ? transaction.netTotalAmount!
            : (transaction.subscriptionAmount ?? ''));
    if (!displayAmount.toUpperCase().contains('USD') &&
        !displayAmount.startsWith('₹') &&
        !displayAmount.startsWith('\$')) {
      displayAmount = 'USD $displayAmount';
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 5.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEAF1F8), Color(0xFF9FBFD8)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white, width: 1.5.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6.r,
            offset: Offset(0, 2.h),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
          child: Column(
            children: [
              _buildInfoRow(
                'Transaction Id',
                (transaction.transactionId ?? transaction.id ?? '-').toString(),
              ),
              SizedBox(height: 6.h),
              _buildInfoRow('Amount', displayAmount),
              SizedBox(height: 6.h),
              _buildInfoRow(
                'Payment Type',
                transaction.paymentType ?? paymentType ?? 'Priority Bookings',
              ),
              SizedBox(height: 6.h),
              _buildStatusRow(context),
              SizedBox(height: 6.h),
              _buildInfoRow(
                'Payment Date',
                _formatDate(ref, transaction.paymentDate ?? ''),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    Widget? customValueWidget,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 1,
          child: Padding(
            padding: EdgeInsets.only(left: 4.w),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 9.5.sp,
                color: const Color(0xFF2B364B),
                fontWeight: FontWeight.w700,
                fontFamily: 'Montserrat',
              ),
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Padding(
            padding: EdgeInsets.only(left: 4.w),
            child: customValueWidget ??
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 9.5.sp,
                    color: const Color(0xFF2B364B),
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Montserrat',
                  ),
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(BuildContext context) {
    final statusText = transaction.paymentStatus?.isNotEmpty == true
        ? transaction.paymentStatus!
        : 'Paid';
    final isPending = statusText.toLowerCase() == 'pending';

    return _buildInfoRow(
      'Payment Status',
      statusText,
      customValueWidget: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            statusText,
            style: TextStyle(
              fontSize: 9.5.sp,
              color: const Color(0xFF2B364B),
              fontWeight: FontWeight.w500,
              fontFamily: 'Montserrat',
            ),
          ),
          if (onShowInvoice != null || onDownloadReceipt != null) ...[
            SizedBox(width: 5.w),
            if (onShowInvoice != null)
              GestureDetector(
                onTap: onShowInvoice,
                child: Text(
                  'Invoice',
                  style: TextStyle(
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E3A8A),
                    fontFamily: 'Montserrat',
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            if (onShowInvoice != null && onDownloadReceipt != null)
              Text(
                ' | ',
                style: TextStyle(
                  fontSize: 9.5.sp,
                  color: const Color(0xFF2B364B),
                  fontFamily: 'Montserrat',
                ),
              ),
            if (onDownloadReceipt != null)
              GestureDetector(
                onTap: isPending ? null : onDownloadReceipt,
                child: Text(
                  'Receipt',
                  style: TextStyle(
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w700,
                    color: isPending
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF1E3A8A),
                    fontFamily: 'Montserrat',
                    decoration: isPending
                        ? TextDecoration.none
                        : TextDecoration.underline,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
