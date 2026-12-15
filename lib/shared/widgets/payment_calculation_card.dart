import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_subscription_model.dart';

enum CalculationBarType { darkNavy, lightGradient, green }

class PaymentCalculationCard extends StatelessWidget {
  final List<SubscriptionItemModel>? items;
  final double? netTotalAmount;
  final double? discountAmount;
  final double? discountReferralAmount;
  final double? grandTotalAmount;
  final double? taxAmount;
  final double? taxPercent;
  final double? totalIncludingTaxAmount;
  final double? discountPercent;
  final double? discountReferralPercent;

  final double? exchangeRate;
  final String? originalCurrency;
  final String? convertedCurrency;

  const PaymentCalculationCard({
    super.key,
    this.items,
    this.netTotalAmount,
    this.discountAmount,
    this.discountReferralAmount,
    this.grandTotalAmount,
    this.taxAmount,
    this.taxPercent,
    this.totalIncludingTaxAmount,
    this.discountPercent,
    this.discountReferralPercent,
    this.exchangeRate,
    this.originalCurrency,
    this.convertedCurrency,
  });

  @override
  Widget build(BuildContext context) {
    double netTotal = netTotalAmount ?? 0.0;
    double discount = discountAmount ?? 0.0;
    double discountReferral = discountReferralAmount ?? 0.0;

    if (items != null && items!.isNotEmpty) {
      netTotal = 0.0;
      discount = 0.0;
      discountReferral = 0.0;
      for (final item in items!) {
        final amt = double.tryParse(item.amount) ?? 0.0;
        netTotal += (item.totalAmount ?? (amt > 0 ? amt : 0.0));
        discount += (item.discountAmount ?? 0.0);
        discountReferral += (item.discountForReferral ?? 0.0);
      }
    } else if (items != null && items!.isEmpty && netTotalAmount == null) {
      netTotal = 0.0;
      discount = 0.0;
      discountReferral = 0.0;
    }

    final calculatedGrandTotal =
        grandTotalAmount ??
        ((netTotal - discount - discountReferral).clamp(0.0, double.infinity));
    final effectiveTaxRate = (taxPercent ?? 10.0) / 100.0;
    final calculatedTax =
        taxAmount ?? (calculatedGrandTotal * effectiveTaxRate);
    final calculatedTotalIncludingTax =
        totalIncludingTaxAmount ?? (calculatedGrandTotal + calculatedTax);

    String formatVal(double val) {
      if (val % 1 == 0) {
        return val.toInt().toString();
      }
      return val.toStringAsFixed(2);
    }

    final hasExchangeInfo =
        originalCurrency != null &&
        convertedCurrency != null &&
        originalCurrency!.trim().toUpperCase() !=
            convertedCurrency!.trim().toUpperCase() &&
        exchangeRate != null &&
        exchangeRate != 1.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.hasBoundedWidth
            ? constraints.maxWidth < 360
            : (MediaQuery.maybeOf(context)?.size.width ?? 400) < 380;

        return Container(
          margin: const EdgeInsets.only(top: 2.0, bottom: 2.0),
          padding: EdgeInsets.all(isNarrow ? 8.0 : 10.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 14,
                spreadRadius: 2,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildCalculationRowBar(
                title: 'NET TOTAL AMOUNT TO PAY:',
                amount: formatVal(netTotal),
                barType: CalculationBarType.darkNavy,
                isNarrow: isNarrow,
              ),
              _buildCalculationRowBar(
                title: discountPercent != null
                    ? 'DISCOUNT AMOUNT (${formatVal(discountPercent!)}%):'
                    : 'DISCOUNT AMOUNT:',
                amount: formatVal(discount),
                barType: CalculationBarType.lightGradient,
                isRedText: true,
                isNarrow: isNarrow,
              ),
              _buildCalculationRowBar(
                title: discountReferralPercent != null
                    ? 'DISCOUNT FOR REFERRAL (${formatVal(discountReferralPercent!)}%):'
                    : 'DISCOUNT FOR REFERRAL:',
                amount: formatVal(discountReferral),
                barType: CalculationBarType.lightGradient,
                isRedText: true,
                isNarrow: isNarrow,
              ),
              _buildCalculationRowBar(
                title: 'GRAND TOTAL AMOUNT TO PAY:',
                amount: formatVal(calculatedGrandTotal),
                barType: CalculationBarType.darkNavy,
                isNarrow: isNarrow,
              ),
              _buildCalculationRowBar(
                title:
                    'CONSUMPTION TAX AMOUNT (${formatVal(taxPercent ?? 10.0)}%):',
                amount: formatVal(calculatedTax),
                barType: CalculationBarType.darkNavy,
                isNarrow: isNarrow,
              ),
              _buildCalculationRowBar(
                title: 'TOTAL AMOUNT INCLUDING TAX:',
                amount: formatVal(calculatedTotalIncludingTax),
                barType: CalculationBarType.green,
                isLast: !hasExchangeInfo,
                isNarrow: isNarrow,
              ),
              if (hasExchangeInfo) ...[
                Container(
                  margin: const EdgeInsets.only(top: 8.0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 6.0,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.currency_exchange,
                        size: 14,
                        color: Color(0xFF4B5563),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Converted from ${originalCurrency!.toUpperCase()} to ${convertedCurrency!.toUpperCase()} (1 ${originalCurrency!.toUpperCase()} = ${exchangeRate!.toStringAsFixed(4)} ${convertedCurrency!.toUpperCase()})',
                          style: GoogleFonts.montserrat(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCalculationRowBar({
    required String title,
    required String amount,
    required CalculationBarType barType,
    bool isRedText = false,
    bool isLast = false,
    bool isNarrow = false,
  }) {
    Decoration decoration;
    Color titleColor;

    switch (barType) {
      case CalculationBarType.green:
        decoration = BoxDecoration(
          color: const Color(0xFF27AE60),
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E824C).withValues(alpha: 0.40),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        );
        titleColor = Colors.white;
        break;

      case CalculationBarType.darkNavy:
        decoration = BoxDecoration(
          color: const Color(0xFF223048),
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF151D2C).withValues(alpha: 0.40),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        );
        titleColor = Colors.white;
        break;

      case CalculationBarType.lightGradient:
        decoration = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEAF4FB), Color(0xFFB5D6EC)],
          ),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.white, width: 0.8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E2838).withValues(alpha: 0.20),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        );
        titleColor = const Color(0xFF1E2838);
        break;
    }

    final amountTextColor = isRedText
        ? const Color(0xFFE53935)
        : const Color(0xFF1E2838);

    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
      padding: EdgeInsets.symmetric(horizontal: isNarrow ? 8 : 12, vertical: 4),
      decoration: decoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.left,
              style: GoogleFonts.montserrat(
                color: titleColor,
                fontWeight: FontWeight.w800,
                fontSize: isNarrow ? 8.0 : 8.5,
                letterSpacing: 0.05,
                height: 1.15,
              ),
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: isNarrow ? 6 : 8),
          Container(
            constraints: BoxConstraints(minWidth: isNarrow ? 74 : 84),
            padding: EdgeInsets.symmetric(
              horizontal: isNarrow ? 6 : 8,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFFCFDEE9), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.6),
                  blurRadius: 1,
                  spreadRadius: 0,
                  offset: const Offset(0, 2),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 1,
                  spreadRadius: 0,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  convertedCurrency ?? originalCurrency ?? 'USD',
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w800,
                    fontSize: isNarrow ? 9.5 : 10.5,
                    color: amountTextColor,
                  ),
                ),
                SizedBox(width: isNarrow ? 4 : 6),
                Text(
                  amount,
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w900,
                    fontSize: isNarrow ? 11.0 : 12.0,
                    color: amountTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
