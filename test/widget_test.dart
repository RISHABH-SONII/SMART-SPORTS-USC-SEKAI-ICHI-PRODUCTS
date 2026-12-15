import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Simple widget smoke test', (WidgetTester tester) async {
    // Build a simple widget container.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Smart Sports'))),
      ),
    );

    // Verify it renders the text.
    expect(find.text('Smart Sports'), findsOneWidget);
  });
}
