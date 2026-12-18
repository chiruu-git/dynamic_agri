import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrimove_frontend/core/theme.dart';
import 'package:agrimove_frontend/features/auth/register_screen.dart';

void main() {
  for (final size in [const Size(1920, 1080), const Size(320, 700)]) {
    testWidgets('Role choices fit at ${size.width} logical pixels',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: const RegisterScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(ChoiceChip), findsNWidgets(5));
      expect(tester.getSize(find.byType(Form)).width, lessThanOrEqualTo(560));
      final buyer = find.widgetWithText(ChoiceChip, 'Buyer');
      await tester.ensureVisible(buyer);
      await tester.tap(buyer);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(buyer).selected, isTrue);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Farmer'))
            .selected,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
