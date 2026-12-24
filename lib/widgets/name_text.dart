import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show Bidi;

/// A name the student wrote, such as a course or file, cut off with dots when
/// it is too long.
///
/// It reads in the direction of its own letters, so in an Urdu app the dots
/// come after the end of an English name. It still starts on the side where
/// the text around it starts.
class NameText extends StatelessWidget {
  const NameText(this.name, {super.key, this.maxLines = 1, this.style});

  final String name;
  final int maxLines;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(
    name,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    textDirection: Bidi.detectRtlDirectionality(name)
        ? TextDirection.rtl
        : TextDirection.ltr,
    textAlign: Directionality.of(context) == TextDirection.rtl
        ? TextAlign.right
        : TextAlign.left,
    style: style,
  );
}
