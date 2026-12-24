import 'package:intl/intl.dart';

import '../services/app_preferences.dart';
import 'roman_urdu.dart';
import 'urdu.dart';

/// [text] in the language chosen in Settings.
///
/// The English text is its own key, so anything without a translation still
/// shows in English. Write parts that change as {name} and pass them in
/// [values]. Text that is saved or compared, such as a task type, stays in
/// English and is only translated where it is shown.
String tr(String text, [Map<String, Object> values = const {}]) {
  final table = switch (AppPreferences.instance.language) {
    'Urdu' => urdu,
    'Roman Urdu' => romanUrdu,
    _ => const <String, String>{},
  };
  return (table[text] ?? text).replaceAllMapped(
    RegExp(r'\{(\w+)\}'),
    (match) => '${values[match[1]] ?? match[0]}',
  );
}

bool get _isUrdu => AppPreferences.instance.language == 'Urdu';

/// [date] written with an English [pattern], such as 'EEE, MMM d', in the
/// language chosen in Settings.
String trDate(String pattern, DateTime date) {
  if (!_isUrdu) return DateFormat(pattern).format(date);
  // Urdu puts the day before the month. The time keeps AM and PM, with a mark
  // that stops them from changing places with the numbers.
  final time = DateFormat('h:mm a').format(date);
  return DateFormat(
    pattern
        .replaceAllMapped(RegExp('(MMMM?) d'), (month) => 'd ${month[1]}')
        .replaceAll(',', '،')
        .replaceAll('h:mm a', "'\u200e$time'"),
    'ur',
  ).format(date);
}

String trTime(DateTime date) => trDate('h:mm a', date);

/// Two dates close together, for example "Aug 3–9".
String trDateRange(DateTime start, DateTime end) {
  final sameMonth = start.month == end.month;
  if (_isUrdu) {
    return '${trDate(sameMonth ? 'd' : 'MMM d', start)} سے ${trDate('MMM d', end)}';
  }
  return sameMonth
      ? '${trDate('MMM d', start)}–${trDate('d', end)}'
      : '${trDate('MMM d', start)}–${trDate('MMM d', end)}';
}

/// Puts dots between [parts]. In Urdu, marks around each dot keep a course
/// code and a number next to it in the right order, and a number stays on one
/// line with the word it counts.
String trJoin(Iterable<String> parts) => _isUrdu
    ? parts
          .map((part) => part.replaceAll(RegExp(r'(?<=\d) '), '\u00a0'))
          .join('\u200f · \u200f')
    : parts.join(' · ');

/// [one] or [many], whichever fits [count]. Both can show it as {n}.
String trCount(int count, String one, String many) =>
    tr(count == 1 ? one : many, {'n': count});

/// A saved choice, such as "3rd Semester" or a department, for showing.
String trOption(String saved) {
  final semester = RegExp(r'^(\d+)\w{2} Semester$').firstMatch(saved)?[1];
  return semester == null || AppPreferences.instance.language == 'English'
      ? tr(saved)
      : tr('Semester {n}', {'n': semester});
}

/// Urdu letters are joined, so spreading them apart would break the words.
double? trSpacing(double spacing) => _isUrdu ? null : spacing;
