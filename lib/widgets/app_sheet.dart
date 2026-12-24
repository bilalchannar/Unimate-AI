import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../models/course_model.dart';
import '../theme/app_palette.dart';
import 'app_tile.dart';

/// Opens a panel from the bottom of the screen with a [title] above
/// [children]. It scrolls when they do not fit.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<Widget> Function(BuildContext context) children,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) {
    final palette = AppPalette.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: palette.secondaryText,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  },
);

/// Lets the student pick one of [courses].
Future<CourseModel?> chooseCourse(
  BuildContext context,
  List<CourseModel> courses, {
  required String title,
}) => showAppSheet<CourseModel>(
  context,
  title: title,
  subtitle: trCount(courses.length, '{n} course', '{n} courses'),
  children: (context) => [
    for (final course in courses)
      AppTile(
        icon: Icons.menu_book_outlined,
        title: course.courseName,
        subtitle: course.courseCode,
        isName: true,
        onTap: () => Navigator.pop(context, course),
      ),
  ],
);
