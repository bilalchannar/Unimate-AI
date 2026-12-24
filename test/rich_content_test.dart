import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/widgets/rich_content.dart';

void main() {
  Future<void> show(WidgetTester tester, String text) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SizedBox(width: 300, child: RichContent(text))),
    ),
  );

  testWidgets('maths is drawn instead of showing LaTeX source', (tester) async {
    await show(
      tester,
      r'If \(\lambda = 2\) then $x^2$ and \[\frac{a}{b}\] hold.',
    );
    expect(find.byType(Math), findsWidgets);
    expect(find.textContaining('lambda', findRichText: true), findsNothing);
    expect(find.textContaining(r'\(', findRichText: true), findsNothing);
    expect(find.textContaining(r'$', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long formula wraps on a narrow screen', (tester) async {
    await show(
      tester,
      r'Expand \(a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p+q+r+s+t+u+v+w+x+y+z=0\).',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('unreadable maths falls back to its source', (tester) async {
    await show(tester, r'Broken \(\frac{a\) here');
    expect(find.text(r'\frac{a'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bold, lists and headings lose their markers', (tester) async {
    await show(tester, '## Steps\n\n* **First** step\n1. Second\nDone');
    expect(find.text('Steps', findRichText: true), findsOneWidget);
    expect(find.text('First step', findRichText: true), findsOneWidget);
    expect(find.text('Second', findRichText: true), findsOneWidget);
    expect(find.textContaining('*', findRichText: true), findsNothing);
  });

  testWidgets('a list that runs on after a sentence is split up', (
    tester,
  ) async {
    await show(tester, r'Points for $x$: * First one. * Second one. 2 * 3 = 6');
    expect(find.text('First one.', findRichText: true), findsOneWidget);
    expect(
      find.text('Second one. 2 * 3 = 6', findRichText: true),
      findsOneWidget,
    );
  });

  test('prices, products and code names stay plain text', () {
    const style = TextStyle();
    for (final text in [
      r'It costs $5 and $10.',
      '2 * 3 * 4 = 24',
      'Use student_record_id here',
      r'A \$5 fee',
    ]) {
      final spans = RichContent.spans(text, style);
      expect(spans, hasLength(1), reason: text);
      expect((spans.single as TextSpan).text, text);
    }
  });

  test('bold text can contain maths', () {
    final spans = RichContent.spans(
      r'**Note \(x\)** end',
      const TextStyle(fontSize: 12),
    );
    expect((spans.first as TextSpan).style!.fontWeight, FontWeight.w700);
    expect(spans.whereType<WidgetSpan>(), isNotEmpty);
    expect((spans.last as TextSpan).text, ' end');
  });
}
