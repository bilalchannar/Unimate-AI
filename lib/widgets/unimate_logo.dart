import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

class UniMateLogo extends StatelessWidget {
  const UniMateLogo({super.key, this.full = false});
  final bool full;

  @override
  Widget build(BuildContext context) {
    // Frame the original transparent artwork. Existing wordmarks need only the cap.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
      ),
      child: ClipRect(
        child: SizedBox(
          width: full ? 60 : 40,
          height: full ? 48 : 36,
          child: OverflowBox(
            minWidth: 80,
            maxWidth: 80,
            minHeight: 103,
            maxHeight: 103,
            child: Transform.translate(
              offset: Offset(0, full ? 0 : 5),
              child: Image.asset(
                'assets/images/unimate_logo.png',
                cacheWidth: 320,
                semanticLabel: full ? 'UniMate' : null,
                excludeFromSemantics: !full,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrandedArea extends StatelessWidget {
  const BrandedArea({super.key, required this.child, this.bottom = true});
  final Widget child;
  final bool bottom;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: bottom,
    child: Column(
      children: [
        const UniMateLogo(full: true),
        Expanded(child: child),
      ],
    ),
  );
}

/// The name next to the logo, which reads "UniMate AI" in every language.
class UniMateWordmark extends StatelessWidget {
  const UniMateWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);
    return Text.rich(
      TextSpan(
        text: 'UniMate',
        children: [
          TextSpan(
            text: ' AI',
            style: TextStyle(color: colors.primary),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      style: TextStyle(
        color: colors.text,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
