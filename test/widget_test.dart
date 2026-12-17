import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/app/app.dart';

void main() {
  testWidgets('foundation app displays its splash identity', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: UniMateApp()));
    await tester.pump();

    expect(find.text('UniMate AI'), findsOneWidget);
    expect(find.text('Your Smart University Companion'), findsOneWidget);
  });
}
