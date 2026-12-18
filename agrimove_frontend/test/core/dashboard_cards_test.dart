import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrimove_frontend/core/dashboard_cards.dart';
import 'package:agrimove_frontend/core/theme.dart';

void main() {
  for (final width in [320.0, 768.0, 1440.0]) {
    testWidgets('Dashboard cards remain compact at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var tapped = false;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(children: [
                DashboardGrid(itemHeight: 70, children: [
                  for (final label in [
                    'Requests',
                    'Vehicles',
                    'Drivers',
                    'Bookings'
                  ])
                    DashboardActionCard(
                        label: label,
                        icon: Icons.local_shipping,
                        color: AppTheme.primary,
                        onTap: () => tapped = true),
                ]),
                const SizedBox(height: 16),
                DashboardGrid(itemHeight: 100, children: [
                  for (final label in [
                    'Total vehicles',
                    'Available vehicles',
                    'Total drivers',
                    'Available drivers'
                  ])
                    DashboardMetricCard(
                        label: label,
                        count: 1,
                        icon: Icons.check_circle,
                        color: AppTheme.primary,
                        background: AppTheme.primaryLight),
                ]),
              ]),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      final card = find.widgetWithText(DashboardActionCard, 'Requests');
      expect(tester.getSize(card).height, 70);
      await tester.tap(card);
      expect(tapped, isTrue);
    });
  }
}
