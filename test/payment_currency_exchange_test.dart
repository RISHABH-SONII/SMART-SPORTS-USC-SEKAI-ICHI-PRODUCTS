import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/shared/widgets/payment_calculation_card.dart';

void main() {
  group('Payment Currency Exchange Tests', () {
    testWidgets('PaymentCalculationCard renders converted currency and exchange banner',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PaymentCalculationCard(
              netTotalAmount: 73.0,
              discountAmount: 0.0,
              discountReferralAmount: 0.0,
              grandTotalAmount: 73.0,
              taxPercent: 10.0,
              taxAmount: 7.3,
              totalIncludingTaxAmount: 80.3,
              originalCurrency: 'CAD',
              convertedCurrency: 'USD',
              exchangeRate: 0.73,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify converted currency USD appears in row headers
      expect(find.textContaining('USD'), findsWidgets);

      // Verify the exchange rate banner is rendered with the exact conversion note
      expect(
        find.textContaining('Converted from CAD to USD (1 CAD = 0.7300 USD)'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.currency_exchange), findsOneWidget);
    });

    testWidgets('PaymentCalculationCard does not show banner when currencies match',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PaymentCalculationCard(
              netTotalAmount: 100.0,
              discountAmount: 0.0,
              discountReferralAmount: 0.0,
              grandTotalAmount: 100.0,
              taxPercent: 10.0,
              taxAmount: 10.0,
              totalIncludingTaxAmount: 110.0,
              originalCurrency: 'USD',
              convertedCurrency: 'USD',
              exchangeRate: 1.0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // No exchange banner should appear
      expect(find.byIcon(Icons.currency_exchange), findsNothing);
      expect(find.textContaining('Converted from'), findsNothing);
    });

    test('Exchange calculation converts branch currency (CAD) to user currency (USD)', () {
      const branchCurrency = 'CAD';
      const userCurrency = 'USD';
      const exchangeRate = 0.73; // 1 CAD = 0.73 USD
      const slotPriceInBranchCurrency = 100.0;

      final slotPriceInUserCurrency = slotPriceInBranchCurrency * exchangeRate;
      expect(slotPriceInUserCurrency, 73.0);

      // Total in user currency converted back to branch currency
      final reconstructedBranchTotal = slotPriceInUserCurrency / exchangeRate;
      expect(reconstructedBranchTotal, closeTo(100.0, 0.0001));
    });
  });
}
