import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yk_academy/main.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {

    await tester.pumpWidget(const YKAcademyApp());

    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}