import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/tr.dart';
import '../theme/app_palette.dart';
import 'app_dialog.dart';

/// Asks for a day between [first] and [last]. Null when the student cancels.
Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) => showDialog<DateTime>(
  context: context,
  builder: (_) => _DateDialog(
    initial: DateUtils.dateOnly(initial),
    // An old deadline can lie outside the days on offer.
    first: DateUtils.dateOnly(initial.isBefore(first) ? initial : first),
    last: DateUtils.dateOnly(initial.isAfter(last) ? initial : last),
  ),
);

/// Asks for a time. Null when the student cancels.
///
/// [suggestions] are one tap away.
Future<TimeOfDay?> pickTime(
  BuildContext context, {
  required TimeOfDay initial,
  required List<TimeOfDay> suggestions,
  String? subtitle,
}) => showDialog<TimeOfDay>(
  context: context,
  builder: (_) => _TimeDialog(
    initial: initial,
    suggestions: suggestions,
    subtitle: subtitle ?? tr('Choose a time'),
  ),
);

class _DateDialog extends StatefulWidget {
  const _DateDialog({
    required this.initial,
    required this.first,
    required this.last,
  });

  final DateTime initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_DateDialog> createState() => _DateDialogState();
}

class _DateDialogState extends State<_DateDialog> {
  late DateTime _date = widget.initial;

  /// Counts the shortcuts used. Each one opens the calendar on its day.
  int _opened = 0;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final shortcuts = {
      tr('Today'): today,
      tr('Tomorrow'): DateUtils.addDaysToDate(today, 1),
      tr('Next week'): DateUtils.addDaysToDate(today, 7),
    };
    return AppDialog(
      icon: Icons.calendar_month_rounded,
      title: trDate('EEE, MMM d, y', _date),
      subtitle: tr('Choose a date'),
      padding: const EdgeInsets.only(top: 14),
      action: tr('Done'),
      onAction: () => Navigator.pop(context, _date),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _Shortcuts(
              children: [
                for (final MapEntry(key: label, value: day)
                    in shortcuts.entries)
                  if (!day.isBefore(widget.first) && !day.isAfter(widget.last))
                    _Shortcut(
                      label: label,
                      selected: day == _date,
                      onTap: () => setState(() {
                        _date = day;
                        _opened++;
                      }),
                    ),
              ],
            ),
          ),
          CalendarDatePicker(
            key: ValueKey(_opened),
            initialDate: _date,
            firstDate: widget.first,
            lastDate: widget.last,
            onDateChanged: (day) => setState(() => _date = day),
          ),
        ],
      ),
    );
  }
}

class _TimeDialog extends StatefulWidget {
  const _TimeDialog({
    required this.initial,
    required this.suggestions,
    required this.subtitle,
  });

  final TimeOfDay initial;
  final List<TimeOfDay> suggestions;
  final String subtitle;

  @override
  State<_TimeDialog> createState() => _TimeDialogState();
}

class _TimeDialogState extends State<_TimeDialog> {
  late int _hour = widget.initial.hour % 12;
  late int _minute = widget.initial.minute;
  late int _half = widget.initial.hour ~/ 12;
  late final _hours = FixedExtentScrollController(initialItem: _hour);
  late final _minutes = FixedExtentScrollController(initialItem: _minute);
  late final _halves = FixedExtentScrollController(initialItem: _half);

  TimeOfDay get _time => TimeOfDay(hour: _half * 12 + _hour, minute: _minute);

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    _halves.dispose();
    super.dispose();
  }

  void _choose(TimeOfDay time) {
    // The hour and minute wheels go round, so take the shorter way.
    void turn(FixedExtentScrollController wheel, int to, int count) {
      var steps = (to - wheel.selectedItem) % count;
      if (count > 2 && steps > count / 2) steps -= count;
      if (count == 2) steps = to - wheel.selectedItem;
      _roll(wheel, steps);
    }

    turn(_hours, time.hour % 12, 12);
    turn(_minutes, time.minute, 60);
    turn(_halves, time.hour ~/ 12, 2);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return AppDialog(
      icon: Icons.schedule_rounded,
      title: _label(_time),
      subtitle: widget.subtitle,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      action: tr('Done'),
      onAction: () => Navigator.pop(context, _time),
      child: Column(
        children: [
          _Shortcuts(
            children: [
              for (final time in widget.suggestions)
                _Shortcut(
                  label: _label(time),
                  selected: time == _time,
                  onTap: () => _choose(time),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // A time reads from left to right in every language.
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 260,
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: palette.tint,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.tintBorder),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _Wheel(
                          controller: _hours,
                          loops: true,
                          labels: [
                            for (var hour = 0; hour < 12; hour++)
                              '${hour == 0 ? 12 : hour}',
                          ],
                          selected: _hour,
                          onChanged: (hour) => setState(() => _hour = hour),
                        ),
                      ),
                      Text(
                        ':',
                        style: TextStyle(
                          color: palette.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: _Wheel(
                          controller: _minutes,
                          loops: true,
                          labels: [
                            for (var minute = 0; minute < 60; minute++)
                              '$minute'.padLeft(2, '0'),
                          ],
                          selected: _minute,
                          onChanged: (minute) =>
                              setState(() => _minute = minute),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _Wheel(
                          controller: _halves,
                          labels: const ['AM', 'PM'],
                          selected: _half,
                          onChanged: (half) => setState(() => _half = half),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _label(TimeOfDay time) =>
      trTime(DateTime(2000, 1, 1, time.hour, time.minute));
}

void _roll(FixedExtentScrollController wheel, int steps) => wheel.animateToItem(
  wheel.selectedItem + steps,
  duration: const Duration(milliseconds: 280),
  curve: Curves.easeOutCubic,
);

class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.controller,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.loops = false,
  });

  final FixedExtentScrollController controller;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final bool loops;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  bool _focused = false;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    final next = widget.controller.selectedItem + step;
    if (widget.loops || (next >= 0 && next < widget.labels.length)) {
      _roll(widget.controller, step);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Focus(
      onKeyEvent: _onKey,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: _focused ? Border.all(color: palette.primary) : null,
        ),
        // A mouse can drag the wheel too, not only a finger.
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            scrollbars: false,
            dragDevices: PointerDeviceKind.values.toSet(),
          ),
          child: CupertinoPicker(
            scrollController: widget.controller,
            itemExtent: 48,
            looping: widget.loops,
            diameterRatio: 1.6,
            squeeze: 1.1,
            selectionOverlay: null,
            onSelectedItemChanged: widget.onChanged,
            children: [
              for (final (index, label) in widget.labels.indexed)
                Center(
                  child: Text(
                    label,
                    style: index == widget.selected
                        ? TextStyle(
                            color: palette.primary,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          )
                        : TextStyle(color: palette.hint, fontSize: 19),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index > 0) const SizedBox(width: 7),
        Expanded(child: child),
      ],
    ],
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? palette.tint : palette.background,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? palette.primary : palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? palette.primary : palette.secondaryText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A form field that shows [value] and opens a picker.
class PickerField extends StatelessWidget {
  const PickerField({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            icon,
            size: 19,
            color: AppPalette.of(context).primary,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 40),
          contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 15, 8, 15),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: TextStyle(
              color: AppPalette.of(context).text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    ),
  );
}
