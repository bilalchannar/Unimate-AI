import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/tr.dart';
import '../models/student_plan.dart';
import '../routes/app_routes.dart';
import 'app_dialog.dart';
import 'app_notice.dart';

/// Tells the student why something did not work: with the message of [error]
/// when it was written for students, otherwise with [fallback]. When the plan is
/// the reason, it also offers the plans.
Future<void> showProblem(
  BuildContext context,
  Object error,
  String fallback,
) async {
  if (error is! PlanLimitError) {
    showNotice(context, error is StateError ? error.message : fallback);
    return;
  }
  final open = await confirmAction(
    context,
    icon: Icons.workspace_premium_outlined,
    title: tr('Get more from UniMate'),
    message: tr(error.message),
    action: tr('See plans'),
    cancel: tr('Not now'),
  );
  if (open && context.mounted) context.push(AppRoutes.plans);
}
