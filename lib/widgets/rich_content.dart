import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:intl/intl.dart' show Bidi;

/// Shows AI text with its **bold**, lists, headings and LaTeX maths laid out.
class RichContent extends StatelessWidget {
  const RichContent(this.text, {this.style, super.key});
  final String text;
  final TextStyle? style;

  static final _displayMath = RegExp(
    r'\\\[(.+?)\\\]|\$\$(.+?)\$\$',
    dotAll: true,
  );
  static final _heading = RegExp(r'^#{1,6}\s+(.+?)\s*#*$');
  static final _bullet = RegExp(r'^(\s*)[-*•]\s+(.+)$');
  static final _numbered = RegExp(r'^(\s*)(\d{1,3}[.)])\s+(.+)$');

  // Gemini sometimes runs a list on after a sentence: "Points: * One. * Two."
  static final _runOnBullet = RegExp(r'(?<=[.:;!?])[ \t]+(?=[*•][ \t]+\S)');

  // Code, \(maths\), $maths$, **bold** and *italic*. A dollar sign only opens
  // maths when it hugs its content, so prices such as "$5 and $10" stay text.
  static final _inline = RegExp(
    r'`([^`\n]+)`'
    r'|\\\((.+?)\\\)'
    r'|(?<![\\$\w])\$(?![\s$])([^$\n]*[^\s$\\])\$(?![\d$])'
    r'|\*\*(?!\s)(.+?)(?<!\s)\*\*'
    r'|(?<![\w*])\*(?![\s*])([^*\n]+?)(?<!\s)\*(?![\w*])',
    dotAll: true,
  );

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final blocks = <Widget>[];
    var start = 0;
    for (final match in _displayMath.allMatches(text)) {
      _addLines(blocks, text.substring(start, match.start), base);
      blocks.add(
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _math(match[1] ?? match[2]!, base, MathStyle.display),
        ),
      );
      start = match.end;
    }
    _addLines(blocks, text.substring(start), base);
    if (blocks.isEmpty) return Text('', style: base);
    final content = blocks.length == 1
        ? blocks.single
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: blocks,
          );
    // The text decides its own direction: an Urdu answer reads from right to
    // left in an English app, and English notes from left to right in Urdu.
    final direction = directionOf(text);
    final around = Directionality.of(context);
    if (direction == around) return content;
    // A short line still starts on the side where its neighbours start.
    final short = blocks.length == 1 && text.length <= 60;
    return DefaultTextStyle.merge(
      textAlign: !short
          ? null
          : around == TextDirection.rtl
          ? TextAlign.right
          : TextAlign.left,
      child: Directionality(textDirection: direction, child: content),
    );
  }

  static TextDirection directionOf(String text) =>
      Bidi.detectRtlDirectionality(text)
      ? TextDirection.rtl
      : TextDirection.ltr;

  /// The inline part of [text], for use inside a larger [Text.rich].
  static List<InlineSpan> spans(String text, TextStyle style) {
    final result = <InlineSpan>[];
    var start = 0;
    for (final match in _inline.allMatches(text)) {
      if (match.start > start) {
        result.add(
          TextSpan(text: text.substring(start, match.start), style: style),
        );
      }
      final maths = match[2] ?? match[3];
      if (maths != null) {
        // Breaking at operators lets a long formula wrap on a phone. A break
        // drops the space after its operator, so that is put back.
        final formula = _tex(maths, style, MathStyle.text);
        final parts = maths.length > 40 ? formula.texBreak().parts : [formula];
        for (final (index, part) in parts.indexed) {
          result.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: index == parts.length - 1
                      ? 0
                      : (style.fontSize ?? 14) * .25,
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: part,
                ),
              ),
            ),
          );
        }
      } else if (match[1] != null) {
        result.add(
          TextSpan(
            text: match[1],
            style: style.copyWith(fontFamily: 'monospace'),
          ),
        );
      } else {
        result.addAll(
          spans(
            match[4] ?? match[5]!,
            match[4] != null
                ? style.copyWith(fontWeight: FontWeight.w700)
                : style.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      start = match.end;
    }
    if (start < text.length) {
      result.add(TextSpan(text: text.substring(start), style: style));
    }
    return result;
  }

  void _addLines(List<Widget> blocks, String part, TextStyle base) {
    final plain = <String>[];
    void flush() {
      final joined = plain.join('\n').trim();
      plain.clear();
      if (joined.isNotEmpty) {
        blocks.add(Text.rich(TextSpan(children: spans(joined, base))));
      }
    }

    for (final line in part.replaceAll(_runOnBullet, '\n').split('\n')) {
      final heading = _heading.firstMatch(line);
      final bullet = _bullet.firstMatch(line);
      final numbered = _numbered.firstMatch(line);
      if (line.trimLeft().startsWith('```')) continue;
      if (heading != null) {
        flush();
        blocks.add(
          Text.rich(
            TextSpan(
              children: spans(
                heading[1]!,
                base.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: (base.fontSize ?? 14) + 2,
                ),
              ),
            ),
          ),
        );
      } else if (bullet != null || numbered != null) {
        flush();
        blocks.add(
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: (bullet ?? numbered)![1]!.length.clamp(0, 8) * 4.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(numbered == null ? '•  ' : '${numbered[2]} ', style: base),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: spans(bullet?[2] ?? numbered![3]!, base),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        plain.add(line);
      }
    }
    flush();
  }

  static Widget _math(String source, TextStyle style, MathStyle mathStyle) =>
      Semantics(
        label: source,
        excludeSemantics: true,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: _tex(source, style, mathStyle),
        ),
      );

  static Math _tex(String source, TextStyle style, MathStyle mathStyle) {
    // JSON turns an under-escaped \frac or \text into a control character.
    final tex = source
        .replaceAll('\f', r'\f')
        .replaceAll('\b', r'\b')
        .replaceAll('\t', r'\t')
        .replaceAll('\r', r'\r')
        .trim();
    return Math.tex(
      tex,
      textStyle: style,
      mathStyle: mathStyle,
      onErrorFallback: (_) => Text(tex, style: style),
    );
  }
}
