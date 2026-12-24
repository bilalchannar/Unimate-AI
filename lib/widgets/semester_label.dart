import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../l10n/tr.dart';
import '../theme/app_palette.dart';

class SemesterLabel extends StatefulWidget {
  const SemesterLabel({super.key});
  @override
  State<SemesterLabel> createState() => _SemesterLabelState();
}

class _SemesterLabelState extends State<SemesterLabel> {
  AppPalette get _colors => AppPalette.of(context);
  late final profile = AuthController().loadCurrentStudentProfile();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: profile,
    builder: (context, snapshot) {
      final number = RegExp(r'\d+')
          .firstMatch(snapshot.data?.currentSemester ?? '')
          ?.group(0);
      return Text(
        tr('Semester {n}', {'n': number?.padLeft(2, '0') ?? '…'}),
        style: TextStyle(
          color: _colors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      );
    },
  );
}
