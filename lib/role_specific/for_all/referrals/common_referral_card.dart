import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/providers/referral_provider.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class CommonReferralCard extends ConsumerWidget {
  final Referral referral;
  final UserRole role;
  final VoidCallback? onTap;

  const CommonReferralCard({
    super.key,
    required this.referral,
    required this.role,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(currentUserProvider);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.white, width: 1),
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
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 14.0,
            ),
            child: Column(
              children: [
                // Row 1: Referral Name (with Resend Mail & Delete Icons)
                _buildInfoRow(
                  label: 'Referral Name',
                  valueWidget: Row(
                    children: [
                      Expanded(
                        child: Text(
                          referral.referralName.trim().isNotEmpty
                              ? referral.referralName
                              : ((referral.createdByName != null && referral.createdByName!.trim().isNotEmpty)
                                  ? referral.createdByName!
                                  : (referral.referredBy != null && referral.referredBy!.trim().isNotEmpty
                                      ? referral.referredBy!
                                      : 'N/A')),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.cardLabelText,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Montserrat',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (referral.status.toLowerCase() != 'subscribed' &&
                          referral.status != '1') ...[
                        GestureDetector(
                          onTap: () => _handleResend(context, ref),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.0),
                            child: Icon(
                              Icons.mark_email_unread_outlined,
                              size: 18,
                              color: AppTheme.cardLabelText,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _handleDelete(context, ref),
                          child: const Padding(
                            padding: EdgeInsets.only(left: 4.0),
                            child: Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: AppTheme.cardLabelText,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Row 2: Referral Email
                _buildInfoRow(
                  label: 'Referral Email',
                  valueWidget: Text(
                    referral.referralEmail.isEmpty
                        ? 'N/A'
                        : referral.referralEmail,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.cardLabelText,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Montserrat',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 10),

                // Row 3: Referred Date
                _buildInfoRow(
                  label: 'Referred Date',
                  valueWidget: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      AppDateUtils.formatGlobalDateString(
                        ref,
                        referral.referredDate,
                        fallback: 'N/A',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.cardLabelText,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Montserrat',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Row 4: Status
                _buildInfoRow(
                  label: 'Status',
                  valueWidget: Text(
                    referral.status.isEmpty ? 'N/A' : referral.status,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.cardLabelText,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Row 5: Subscribed Date
                _buildInfoRow(
                  label: 'Subscribed Date',
                  valueWidget: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      AppDateUtils.formatGlobalDateString(
                        ref,
                        referral.subscribedDate,
                        fallback: 'N/A',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.cardLabelText,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Montserrat',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Row 6: Referral Link
                _buildInfoRow(
                  label: 'Referral Link',
                  valueWidget: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (referral.referralLink != null &&
                                referral.referralLink!.isNotEmpty) {
                              Clipboard.setData(
                                ClipboardData(text: referral.referralLink!),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Link copied to clipboard'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          child: Text(
                            referral.referralLink ?? 'N/A',
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.cardLinkText,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                        ),
                      ),
                      if (referral.referralLink != null &&
                          referral.referralLink!.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: referral.referralLink!),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Link copied to clipboard'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(left: 6.0, top: 1.0),
                            child: Icon(
                              Icons.copy_outlined,
                              size: 16,
                              color: AppTheme.cardLabelText,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow({required String label, required Widget valueWidget}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.cardLabelText,
              fontWeight: FontWeight.w700,
              fontFamily: 'Montserrat',
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: valueWidget,
        ),
      ],
    );
  }

  Future<bool?> _showConfirmationDialog({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmText,
    bool isDelete = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFD6E9F8),
                  Color(0xFFE3F9FF),
                ],
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top Info Container
                Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x80E5F3FD),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFBCE3F7),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E2838),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1E2838),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Bottom Action Buttons Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Cancel Button
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(false),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFEAF1F8),
                              Color(0xFFCBDCE9),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Cancel',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            color: const Color(0xFF1E2838),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Confirm / Action Button
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(true),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: isDelete
                              ? const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFFF5252),
                                    Color(0xFFD32F2F),
                                  ],
                                )
                              : const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF243248),
                                    Color(0xFF141C29),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          confirmText,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleResend(BuildContext context, WidgetRef ref) async {
    final confirm = await _showConfirmationDialog(
      context: context,
      title: 'Resend Invite',
      message: 'Do you want to resend the referral invitation?',
      confirmText: 'Resend',
    );

    if (confirm == true) {
      try {
        await ref
            .read(referralProvider.notifier)
            .resendReferral(
              referralId: referral.id ?? 0,
              email: referral.referralEmail,
              message: "this is test invite",
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invite resent successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to resend invite: $e')),
          );
        }
      }
    }
  }

  Future<void> _handleDelete(BuildContext context, WidgetRef ref) async {
    final confirm = await _showConfirmationDialog(
      context: context,
      title: 'Delete Referral',
      message: 'Are you sure you want to delete this referral?',
      confirmText: 'Delete',
      isDelete: true,
    );

    if (confirm == true) {
      if (context.mounted) AppLoader.show(context);
      try {
        await ref
            .read(referralProvider.notifier)
            .deleteReferral(referral.id ?? 0);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Referral deleted successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete referral: $e')),
          );
        }
      } finally {
        if (context.mounted) {
          AppLoader.hide(context);
        }
      }
    }
  }
}
