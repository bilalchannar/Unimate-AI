import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/models/attendance_model.dart';

void main() {
  group('AttendanceCalculations', () {
    test('calculates reference example below required attendance', () {
      final result = AttendanceCalculations.calculate(
        held: 24,
        attended: 17,
        requiredPercent: 75,
      );

      expect(result.current, closeTo(70.8333, 0.001));
      expect(result.classesToRecover, 4);
      expect(result.allowedAbsences, 0);
    });

    test('calculates future absences when attendance meets target', () {
      final result = AttendanceCalculations.calculate(
        held: 20,
        attended: 16,
        requiredPercent: 75,
      );

      expect(result.current, 80);
      expect(result.classesToRecover, 0);
      expect(result.allowedAbsences, 1);
    });

    test('handles zero classes without division errors', () {
      final result = AttendanceCalculations.calculate(
        held: 0,
        attended: 0,
        requiredPercent: 75,
      );

      expect(result.current, 0);
      expect(result.classesToRecover, 0);
      expect(result.allowedAbsences, 0);
    });
  });
}
