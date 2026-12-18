import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrimove_frontend/core/theme.dart';
import 'package:agrimove_frontend/features/farmer/farmer_profile_screen.dart';

void main() {
  testWidgets('Profile shows details and saves edits', (tester) async {
    var name = '';
    final user = <String, dynamic>{
      'fullName': 'Demo Farmer',
      'email': 'farmer@example.test',
      'phone': '9876543210',
      'address': {'city': 'Kolar'},
    };
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: FarmerProfileScreen(
          onNameChanged: (value) => name = value,
          loadProfile: () async => {
            'ok': true,
            'data': {'user': user}
          },
          updateProfile: (fields) async {
            user.addAll(fields);
            return {
              'ok': true,
              'data': {'user': user}
            };
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('farmer@example.test'), findsOneWidget);
    expect(find.text('Kolar'), findsOneWidget);
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Updated Farmer');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(name, 'Updated Farmer');
    expect(find.text('Updated Farmer'), findsWidgets);
  });

  testWidgets('Profile offers retry on load failure', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: FarmerProfileScreen(loadProfile: () async {
        attempts++;
        return {'ok': false, 'message': 'Could not load profile'};
      }),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Could not load profile'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });
}
