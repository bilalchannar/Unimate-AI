import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/widgets/icon_label.dart';

void main() {
  testWidgets('the icon sits before or after its text', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            IconLabel.dot('50%', style: TextStyle(color: Colors.red)),
            IconLabel(
              'Revise',
              icon: Icons.arrow_forward,
              iconAfter: true,
              style: TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    );
    double x(Finder finder) => tester.getCenter(finder).dx;
    expect(x(find.byIcon(Icons.circle)), lessThan(x(find.text('50%'))));
    expect(tester.widget<Icon>(find.byIcon(Icons.circle)).color, Colors.red);
    expect(
      x(find.byIcon(Icons.arrow_forward)),
      greaterThan(x(find.text('Revise'))),
    );
  });

  test('screens do not type symbols that need a downloaded font', () {
    final symbols = RegExp(
      r'[\u2190-\u21FF\u2300-\u23FF\u2460-\u27BF\u{1F000}-\u{1FAFF}]',
      unicode: true,
    );
    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final (index, line) in file.readAsLinesSync().indexed)
            if (!line.trimLeft().startsWith('//') && symbols.hasMatch(line))
              '${file.path}:${index + 1}',
    ];
    expect(found, isEmpty);
  });
}
