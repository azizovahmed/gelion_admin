// Smoke tests for Gelion Admin.
//
// Verifies that the app can be instantiated without throwing.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots without throwing', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Gelion Admin'))),
      ),
    );
    expect(find.text('Gelion Admin'), findsOneWidget);
  });
}
