import 'unimate_logo.dart';

import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_palette.dart';

class AcademicHeader extends StatelessWidget {
  const AcademicHeader({required this.semester, super.key});
  final String semester;

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(bottom: BorderSide(color: AppPalette.of(context).divider)),
    ),
    child: Row(
      children: [
        const UniMateLogo(),
        const SizedBox(width: 9),
        Expanded(
          child: FittedBox(
            alignment: AlignmentDirectional.centerStart,
            fit: BoxFit.scaleDown,
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'UniMate',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: AppPalette.of(context).tint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: AppPalette.of(context).primary,
                size: 13,
              ),
              const SizedBox(width: 5),
              Text(
                tr('Semester {n}', {
                  'n':
                      RegExp(r'\d+')
                          .firstMatch(semester)
                          ?.group(0)
                          ?.padLeft(2, '0') ??
                      '—',
                }),
                style: TextStyle(
                  color: AppPalette.of(context).primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
