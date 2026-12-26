import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/scr/login_screen.dart';

void main() {
  testWidgets('login screen shows the luggage image and sign-in options', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'images/login_bag.jpg');
    expect(find.text('Sign in'), findsNWidgets(2));
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);
  });

  testWidgets('sign-in button uses the app teal color', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Sign in'),
    );
    expect(button.style?.backgroundColor?.resolve({}), const Color(0xFF79C6C8));
  });
}
