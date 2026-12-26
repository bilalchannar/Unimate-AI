import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unimate_ai/l10n/roman_urdu.dart';
import 'package:unimate_ai/l10n/tr.dart';
import 'package:unimate_ai/l10n/urdu.dart';
import 'package:unimate_ai/services/app_preferences.dart';

/// Texts that are translated from a variable, so not written inside tr().
const _values = {
  'Assignment', 'Quiz', 'Exam', 'Assignments', 'Quizzes', 'Exams', //
  'Materials', 'High', 'Medium', 'Low', 'Easy', 'Hard', 'Short', 'Detailed',
  'Short notes', 'Detailed notes', 'Short summary', 'Detailed summary',
  'Home', 'Courses', 'Planner', 'AI Tutor', 'Profile', 'Other',
  'Computer Science', 'Software Engineering', 'Information Technology',
  'Electrical Engineering', 'Business Administration',
  'Good morning', 'Good afternoon', 'Good evening',
  'Planner unavailable', 'Attendance unavailable',
  'Academic record unavailable',
};

const _literal = r"'((?:[^'\\\n]|\\.)*)'";

/// Every English text in the app that is shown through a translation.
Map<String, String> _textsInCode() {
  final found = {for (final value in _values) value: 'values'};
  final inTr = [
    RegExp('\\btr\\(\\s*$_literal'),
    RegExp('\\btr\\(\\s*[^\'()]*\\?\\s*$_literal'),
    RegExp('\\btr\\(\\s*[^\'()]*\\?\\s*$_literal\\s*:\\s*$_literal'),
    RegExp('\\btr\\([^\'()]*\\?\\?\\s*$_literal'),
    RegExp('\\btrCount\\([^\']*$_literal,\\s*$_literal'),
  ];
  // Messages reach the screen through showNotice() or an error field.
  final messages = [
    RegExp(
      '(?:StateError|FormatException|AuthException|_notice|_showMessage'
      '|showNotice\\(\\s*context,|showProblem\\(\\s*context,\\s*\\w+,'
      '|PlanLimitError)\\(?\\s*$_literal',
    ),
    RegExp(
      '(?:showNotice|_notice)\\([^;\']*\\?\\s*$_literal\\s*:\\s*$_literal',
    ),
  ];
  final sentence = RegExp("(?<=[\\s(])$_literal");
  // The AI server answers in English, and the app shows it translated.
  final server = File('backend/main.py').readAsStringSync();
  final answers = RegExp(
    "(?:fail\\(\\d+, |HTTPException\\(\\d+, |return |': )'([A-Z][^']* [^']*\\.)'",
  );
  for (final match in answers.allMatches(server)) {
    found[match[1]!] = 'backend/main.py';
  }
  for (final file in Directory('lib').listSync(recursive: true)) {
    if (file is! File || !file.path.endsWith('.dart')) continue;
    final path = file.path.replaceAll(r'\', '/');
    if (path.contains('/l10n/') || path.contains('/config/')) continue;
    final code = file.readAsStringSync().replaceAll(
      RegExp(r'^\s*//.*$', multiLine: true),
      '',
    );
    for (final pattern in [...inTr, ...messages]) {
      for (final match in pattern.allMatches(code)) {
        for (var i = 1; i <= match.groupCount; i++) {
          final text = match[i]!;
          if (!text.contains(r'$')) found[_unescape(text)] = path;
        }
      }
    }
    if (path.contains('/controllers/') || path.contains('/services/')) {
      for (final match in sentence.allMatches(code)) {
        final text = match[1]!;
        if (RegExp(r'^[A-Z][^$]* [^$]*\.$').hasMatch(text)) {
          found[_unescape(text)] = path;
        }
      }
    }
  }
  return found;
}

String _unescape(String text) =>
    text.replaceAll(r"\'", "'").replaceAll(r'\n', '\n');

List<String> _placeholders(String text) =>
    [for (final match in RegExp(r'\{\w+\}').allMatches(text)) match[0]!]
      ..sort();

void main() {
  tearDown(() async {
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.instance.load();
  });

  test('every text on screen has an Urdu and a Roman Urdu translation', () {
    final texts = _textsInCode();
    expect(texts.length, greaterThan(600));
    final missing = {
      for (final MapEntry(key: text, value: path) in texts.entries)
        if (!urdu.containsKey(text) || !romanUrdu.containsKey(text)) text: path,
    };
    expect(missing, isEmpty);
  });

  test('no translation is left over from a text that is gone', () {
    final code = StringBuffer(File('backend/main.py').readAsStringSync());
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is File && !file.path.contains('l10n')) {
        code.write(file.readAsStringSync());
      }
    }
    final all = _unescape('$code');
    final generated = _values;
    expect([
      for (final text in urdu.keys)
        if (!all.contains(text) && !generated.contains(text)) text,
    ], isEmpty);
  });

  test('translations keep the parts that change and are really Urdu', () {
    expect(urdu.keys.toSet(), romanUrdu.keys.toSet());
    for (final text in urdu.keys) {
      expect(_placeholders(urdu[text]!), _placeholders(text), reason: text);
      expect(
        _placeholders(romanUrdu[text]!),
        _placeholders(text),
        reason: text,
      );
      expect(
        romanUrdu[text]!.contains(RegExp(r'[\u0600-\u06ff]')),
        isFalse,
        reason: 'Roman Urdu uses English letters: $text',
      );
    }
    final sameAsEnglish = [
      for (final text in urdu.keys)
        if (!urdu[text]!.contains(RegExp(r'[\u0600-\u06ff]'))) text,
    ];
    expect(sameAsEnglish, ['you@example.com', 'GPA', 'CGPA']);
  });

  test('tr follows the chosen language and fills in values', () async {
    expect(tr('{n} questions', {'n': 5}), '5 questions');
    expect(trCount(1, '{n} course', '{n} courses'), '1 course');
    expect(trOption('3rd Semester'), '3rd Semester');
    await AppPreferences.instance.setLanguage('Roman Urdu');
    expect(tr('{n} questions', {'n': 5}), '5 sawal');
    expect(trOption('3rd Semester'), 'Semester 3');
    expect(tr('My own course'), 'My own course');
    await AppPreferences.instance.setLanguage('Urdu');
    expect(tr('Save'), 'محفوظ کریں');
    expect(trOption('Computer Science'), 'کمپیوٹر سائنس');
    expect(trSpacing(1), isNull);
  });
}
