import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/views/login_screen.dart';
import 'package:unimate_ai/views/signup_screen.dart';

void main() {
  testWidgets('login view displays the approved sign-in content', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(
      find.text('Your academic companion is ready when you are.'),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('signup view includes academic information and consent', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignupScreen()));

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('University name'), findsOneWidget);
    expect(find.text('Degree program'), findsOneWidget);
    expect(find.text('Current semester'), findsOneWidget);
    expect(
      find.text('I agree to the Terms of Service and Privacy Policy.'),
      findsOneWidget,
    );
  });
}
