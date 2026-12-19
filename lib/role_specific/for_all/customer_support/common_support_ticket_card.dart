import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

class CommonSupportTicketCard extends ConsumerWidget {
  final SupportTicket ticket;
  final UserRole role;
  final VoidCallback? onTap;

  const CommonSupportTicketCard({
    super.key,
    required this.ticket,
    required this.role,
    this.onTap,
  });

  String _toTitleCase(String text) {
    if (text.trim().isEmpty) return text;
    return text.trim().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String complainant = ticket.ticketFrom ?? ticket.complainantName ?? 'N/A';
    if (complainant != 'N/A') {
      complainant = _toTitleCase(complainant);
    }
    if (ticket.complainantRole != null && ticket.complainantRole!.isNotEmpty) {
      complainant += ' (${_toTitleCase(ticket.complainantRole!)})';
    }

    String rawDate = ticket.date ?? ticket.complaintDate ?? 'N/A';
    String formattedDate = rawDate;
    if (rawDate != 'N/A') {
      try {
        final parsedDate = AppDateUtils.parseDate(rawDate) ??
            DateTime.tryParse(rawDate);
        if (parsedDate != null) {
          formattedDate = AppDateUtils.formatGlobalDate(ref, parsedDate);
        }
      } catch (_) {}
    }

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
                // Row 1: Title
                _buildInfoRow(
                  label: 'Title',
                  valueWidget: Text(
                    ticket.title.isEmpty ? 'N/A' : _toTitleCase(ticket.title),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.cardLabelText,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Montserrat',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 10),

                // Row 2: Category
                _buildInfoRow(
                  label: 'Category',
                  valueWidget: Text(
                    ticket.category.isEmpty
                        ? 'N/A'
                        : _toTitleCase(ticket.category),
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

                // Row 3: Description
                _buildInfoRow(
                  label: 'Description',
                  valueWidget: ticket.description.isEmpty
                      ? const Text(
                          'N/A',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.cardLabelText,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Montserrat',
                          ),
                        )
                      : HtmlWidget(
                          ticket.description,
                          textStyle: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.cardLabelText,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Montserrat',
                          ),
                        ),
                ),
                const SizedBox(height: 10),

                // Row 4: Complaint From
                _buildInfoRow(
                  label: 'Complaint From',
                  valueWidget: Text(
                    complainant,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.cardLabelText,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Row 5: Date
                _buildInfoRow(
                  label: 'Date',
                  valueWidget: Text(
                    formattedDate,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.cardLabelText,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Montserrat',
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Row 6: Status
                _buildInfoRow(
                  label: 'Status',
                  valueWidget: Align(
                    alignment: Alignment.centerLeft,
                    child: _buildStatusButton(ticket.status),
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
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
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
        ),
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: valueWidget,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusButton(String status) {
    final displayStatus = status.trim().isEmpty ? 'React' : _toTitleCase(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 7),
      decoration: BoxDecoration(
        gradient: AppTheme.darkNavyGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        displayStatus,
        style: GoogleFonts.montserrat(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
