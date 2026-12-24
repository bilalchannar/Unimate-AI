import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

/// Flutter's own Urdu texts, but with Urdu letters above the calendar days.
/// Flutter shows S, M, T there even in Urdu.
class UrduCalendar extends MaterialLocalizationUr {
  UrduCalendar._()
    : super(
        fullYearFormat: DateFormat.y('ur'),
        compactDateFormat: DateFormat.yMd('ur'),
        shortDateFormat: DateFormat.yMMMd('ur'),
        mediumDateFormat: DateFormat.MMMEd('ur'),
        longDateFormat: DateFormat.yMMMMEEEEd('ur'),
        yearMonthFormat: DateFormat.yMMMM('ur'),
        shortMonthDayFormat: DateFormat.MMMd('ur'),
        decimalFormat: NumberFormat.decimalPattern('ur'),
        twoDigitZeroPaddedFormat: NumberFormat('00', 'ur'),
      );

  static const LocalizationsDelegate<MaterialLocalizations> delegate =
      _UrduCalendarDelegate();

  /// From Sunday to Saturday.
  @override
  List<String> get narrowWeekdays => const ['ا', 'پ', 'م', 'ب', 'ج', 'ج', 'ہ'];
}

class _UrduCalendarDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _UrduCalendarDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ur';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      // Loads the Urdu month and day names first.
      GlobalMaterialLocalizations.delegate
          .load(locale)
          .then((_) => UrduCalendar._());

  @override
  bool shouldReload(_UrduCalendarDelegate old) => false;
}
