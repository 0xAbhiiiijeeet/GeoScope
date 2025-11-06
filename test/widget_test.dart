import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoscope/main.dart';
void main() {
  testWidgets('GeoScope app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const GeoScopeApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}