import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/auth/widgets/social_row.dart';

void main() {
  testWidgets('SocialRow renders cleanly without overflow on various screen widths', (tester) async {
    for (final screenWidth in [320.0, 360.0, 375.0, 390.0, 412.0]) {
      final availableWidth = screenWidth - 64.0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: availableWidth,
                child: const SocialRow(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'Failed at screen width $screenWidth');

      for (final label in ['Google', 'Apple', 'Facebook']) {
        final textFinder = find.text(label);
        expect(textFinder, findsOneWidget);
        final renderBox = tester.renderObject(textFinder) as RenderBox;
        expect(renderBox.hasSize, isTrue);
      }
    }
  });

  testWidgets('SocialRow handles large text scale without throwing overflow error', (tester) async {
    final availableWidth = 360.0 - 64.0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: availableWidth,
                child: const SocialRow(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
