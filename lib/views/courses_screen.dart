import '../l10n/tr.dart';
import '../services/student_store.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../models/course_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = CoursesController();
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    StudentStore.changed.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    StudentStore.changed.removeListener(_load);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _controller.load();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final courses = _controller.courses.where((course) {
      final value = _query.toLowerCase();
      return course.courseName.toLowerCase().contains(value) ||
          course.courseCode.toLowerCase().contains(value);
    }).toList();

    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    color: _colors.primary,
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                      children: [
                        Text(tr('YOUR STUDY SPACE'), style: _eyebrow),
                        const SizedBox(height: 5),
                        Text(tr('My courses'), style: _title),
                        const SizedBox(height: 2),
                        Text(
                          tr('Your learning, organized by course.'),
                          style: _subtitle,
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: () => context.push(AppRoutes.resources),
                            icon: const Icon(
                              Icons.folder_open_outlined,
                              size: 17,
                            ),
                            label: Text(tr('Resources library')),
                            style: TextButton.styleFrom(
                              foregroundColor: _colors.primary,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: () => context.push(AppRoutes.attendance),
                            icon: const Icon(
                              Icons.fact_check_outlined,
                              size: 17,
                            ),
                            label: Text(tr('Attendance calculator')),
                            style: TextButton.styleFrom(
                              foregroundColor: _colors.primary,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: () => context.push(AppRoutes.weakTopics),
                            icon: const Icon(Icons.insights_outlined, size: 17),
                            label: Text(tr('Weak topics')),
                            style: TextButton.styleFrom(
                              foregroundColor: _colors.primary,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            hintText: tr('Search courses'),
                            prefixIcon: Icon(
                              Icons.search,
                              color: _colors.secondaryText,
                            ),
                            filled: true,
                            fillColor: _colors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: _colors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: _colors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: 27),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr('CURRENT SEMESTER'),
                                style: _eyebrow,
                              ),
                            ),
                            Text(
                              trCount(
                                _controller.courses.length,
                                '{n} course',
                                '{n} courses',
                              ),
                              style: TextStyle(
                                color: _colors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_controller.isLoading)
                          Padding(
                            padding: EdgeInsets.all(36),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: _colors.primary,
                              ),
                            ),
                          )
                        else if (_controller.errorMessage != null)
                          _message(
                            tr(_controller.errorMessage!),
                            onRetry: _load,
                          )
                        else if (courses.isEmpty)
                          _message(
                            _query.isEmpty
                                ? tr(
                                    'No courses yet. Add a course to get started.',
                                  )
                                : tr('No courses match your search.'),
                          )
                        else
                          ...courses.asMap().entries.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _CourseCard(
                                course: entry.value,
                                color: _courseColor(_colors, entry.key),
                                onTap: () async {
                                  await context.push(
                                    '${AppRoutes.courseDetail}?id=${Uri.encodeComponent(entry.value.courseId)}',
                                  );
                                  if (mounted) await _load();
                                },
                              ),
                            ),
                          ),
                        const SizedBox(height: 70),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const Align(
        heightFactor: 1,
        child: SizedBox(
          width: 640,
          child: MainBottomNavigation(selectedIndex: 1),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: tr('Add course'),
        onPressed: () async {
          final saved = await context.push<bool>(AppRoutes.addCourse);
          if (!mounted) return;
          if (saved == true) {
            _searchController.clear();
            _query = '';
          }
          await _load();
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 26),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _message(String message, {VoidCallback? onRetry}) => Container(
    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
    alignment: Alignment.center,
    decoration: _cardDecoration(_colors),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: _colors.secondaryText),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(tr('Try again'))),
      ],
    ),
  );

  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: trSpacing(.15),
  );
  TextStyle get _title =>
      TextStyle(color: _colors.text, fontSize: 27, fontWeight: FontWeight.w700);
  TextStyle get _subtitle =>
      TextStyle(color: _colors.secondaryText, fontSize: 13);
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.color,
    required this.onTap,
  });
  final CourseModel course;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppPalette.of(context).surface,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
        decoration: _cardDecoration(AppPalette.of(context)),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.menu_book_outlined, color: color, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.courseName,
                        style: TextStyle(
                          color: AppPalette.of(context).text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        trJoin([
                          course.courseCode,
                          tr('{n} credit hours', {'n': course.creditHours}),
                        ]),
                        style: TextStyle(
                          color: AppPalette.of(context).secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppPalette.of(context).hint),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('Course progress'),
                    style: TextStyle(
                      color: AppPalette.of(context).secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '${course.progress}%',
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: course.progress / 100,
                minHeight: 5,
                backgroundColor: AppPalette.of(context).track,
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Color _courseColor(AppPalette colors, int index) =>
    [colors.primary, AppColors.accent, colors.secondary][index % 3];

BoxDecoration _cardDecoration(AppPalette colors) => BoxDecoration(
  color: colors.surface,
  borderRadius: BorderRadius.circular(17),
  border: Border.all(color: colors.border),
  boxShadow: [
    BoxShadow(
      color: Colors.black.withValues(alpha: .035),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ],
);
