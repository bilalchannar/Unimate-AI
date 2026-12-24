import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'name_text.dart';

/// A form field that opens a rounded menu and marks the current choice.
class AppDropdown<T> extends StatefulWidget {
  const AppDropdown({
    required this.value,
    required this.options,
    required this.textOf,
    required this.onChanged,
    this.decoration = const InputDecoration(),
    this.style,
    this.validator,
    super.key,
  });

  final T? value;
  final List<T> options;
  final String Function(T option) textOf;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;

  /// The choice as it shows in the closed field.
  final TextStyle? style;
  final FormFieldValidator<T>? validator;

  @override
  State<AppDropdown<T>> createState() => _AppDropdownState<T>();
}

class _AppDropdownState<T> extends State<AppDropdown<T>> {
  late T? _value = widget.value;

  @override
  void didUpdateWidget(AppDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) _value = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final hint = widget.decoration.hintText;
    final style = TextStyle(color: palette.text, fontSize: 14.5);
    final field = DropdownButtonFormField<T>(
      initialValue: widget.value,
      isExpanded: true,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: palette.secondaryText,
      ),
      borderRadius: BorderRadius.circular(16),
      menuMaxHeight: 340,
      decoration: widget.decoration,
      hint: hint == null
          ? null
          : Text(
              hint,
              overflow: TextOverflow.ellipsis,
              style: style
                  .copyWith(color: palette.hint)
                  .merge(widget.decoration.hintStyle),
            ),
      validator: widget.validator,
      selectedItemBuilder: (_) => [
        for (final option in widget.options)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: NameText(
              widget.textOf(option),
              style: style.merge(widget.style),
            ),
          ),
      ],
      items: [
        for (final option in widget.options)
          DropdownMenuItem(
            value: option,
            child: Row(
              children: [
                Expanded(
                  child: NameText(
                    widget.textOf(option),
                    style: option == _value
                        ? style.copyWith(
                            color: palette.primary,
                            fontWeight: FontWeight.w700,
                          )
                        : style,
                  ),
                ),
                if (option == _value)
                  Icon(Icons.check_rounded, color: palette.primary, size: 19),
              ],
            ),
          ),
      ],
      onChanged: widget.onChanged == null
          ? null
          : (value) {
              setState(() => _value = value);
              widget.onChanged!(value);
            },
    );
    // Opens the menu exactly as wide as the field.
    return ButtonTheme(alignedDropdown: true, child: field);
  }
}
