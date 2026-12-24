import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/widgets/app_notice.dart';

void main() {
  testWidgets('Upload messages show outcomes and hide internal errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Resources'))),
    );
    final context = tester.element(find.text('Resources'));
    showNotice(context, 'PDF uploaded.', success: true);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    expect(find.text('PDF uploaded.'), findsOneWidget);
    showNotice(context, 'StorageException: https://invalid.test/private');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.textContaining('private'), findsNothing);
    expect(find.textContaining('Check your connection'), findsOneWidget);
  });
}
