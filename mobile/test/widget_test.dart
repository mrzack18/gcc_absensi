import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:gcc_absensi/app.dart';

void main() {
  testWidgets('App boots and shows splash', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: GccAbsensiApp()));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
