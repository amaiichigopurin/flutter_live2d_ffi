import 'package:flutter/material.dart';
import 'package:flutter_live2d_ffi_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the Live2D example shell', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Flutter Live2D FFI Plugin Example'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
  });
}
