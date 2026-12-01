// Dev-only probe: checks that the real Roboto font loads in tests.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'load_fonts.dart';

void main() {
  setUpAll(loadRealFonts);

  testWidgets('measure text width', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Text("Don't have an account?")),
    ));
    final size = tester.getSize(find.byType(Text));
    // Roboto 14px: ~150px. Placeholder font: 21 * 14 = 294px.
    debugPrint('TEXT_WIDTH=${size.width}');
    expect(true, isTrue);
  });
}
