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

  testWidgets('A new screen does not make a notice stay longer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('First'))),
    );
    final context = tester.element(find.text('First'));
    showNotice(context, 'Saved.', success: true);
    await tester.pumpAndSettle();
    // Two of its three seconds pass before the next screen opens.
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Second')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Saved.'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.text('Saved.'), findsNothing);
  });
}
