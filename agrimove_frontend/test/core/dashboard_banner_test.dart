import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrimove_frontend/core/dashboard_banner.dart';
import 'package:agrimove_frontend/core/theme.dart';
import 'package:agrimove_frontend/features/auth/auth_frame.dart';

void main() {
  for (final width in [320.0, 1200.0]) {
    testWidgets('Dashboard banner fits at width $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
            body: DashboardBanner(
          section: 'Farmer workspace',
          title: 'Welcome back',
          description: 'Plan transport and track deliveries.',
        )),
      ));
      expect(find.text('Welcome back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Delivery notice offers the verification action', (tester) async {
    var continued = false;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
          body: AuthNotice(
        message: 'Your account was created. Email delivery is pending.',
        onContinue: () => continued = true,
      )),
    ));
    await tester.tap(find.text('Continue to verification'));
    expect(continued, isTrue);
  });
}
