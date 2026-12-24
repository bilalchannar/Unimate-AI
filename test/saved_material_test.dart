import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/models/ai_material_model.dart';
import 'package:unimate_ai/widgets/controller_scope.dart';

void main() {
  test('saved notes and summaries reopen with the version that was saved', () {
    final notes = SavedMaterial.fromMap('n1', {
      'documentTitle': 'Cells',
      'courseName': 'Biology',
      'notesType': 'Short',
      'updatedAt': DateTime(2026, 12, 24),
      'topics': [
        {
          'title': 'ATP',
          'points': ['Energy'],
          'definitions': [
            {'term': 'ATP', 'definition': 'Energy carrier'},
          ],
        },
      ],
    }, isSummary: false);
    expect(notes.type, 'Short');
    expect(notes.savedAt, DateTime(2026, 12, 24));
    expect(notes.result.shortNotes.single.definitions.single.term, 'ATP');
    expect(notes.result.detailedNotes, isEmpty);

    final summary = SavedMaterial.fromMap('s1', {
      'documentTitle': 'Cells',
      'summaryType': 'Detailed',
      'summary': 'Long text',
      'keyPoints': ['One'],
    }, isSummary: true);
    expect(summary.result.detailedSummary, 'Long text');
    expect(summary.result.shortSummary, '');
    expect(summary.result.keyPoints, ['One']);
  });

  testWidgets('a form dialog closes without using disposed controllers', (
    tester,
  ) async {
    final name = TextEditingController(text: 'Physics');
    String? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => saved = await showDialog<String>(
              context: context,
              builder: (context) => ControllerScope(
                controllers: [name],
                child: AlertDialog(
                  content: TextField(controller: name, autofocus: true),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, name.text),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(saved, 'Physics');
    expect(() => name.addListener(() {}), throwsFlutterError);
  });
}
