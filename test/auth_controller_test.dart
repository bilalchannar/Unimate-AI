import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/controllers/auth_controller.dart';

void main() {
  test('email validation accepts a university email address', () {
    final controller = AuthController();

    expect(controller.isValidEmail('student@university.edu'), isTrue);
  });

  test('email validation rejects an invalid address', () {
    final controller = AuthController();

    expect(controller.isValidEmail('not-an-email'), isFalse);
  });
}
